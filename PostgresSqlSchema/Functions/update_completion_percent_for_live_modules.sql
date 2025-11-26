CREATE OR REPLACE FUNCTION public.update_completion_percent_for_live_modules(par_newpercent integer, par_oldpercent integer)
 RETURNS TABLE(userid integer, moduleid integer, eventidentifier character varying)
 LANGUAGE plpgsql
AS $function$
begin
    create temporary table t$tobeupdatedusers
    (userid integer,
        moduleid integer,
        eventidentifier varchar(100));

    if (par_newpercent < par_oldpercent) then
        
        insert into t$tobeupdatedusers
         select ma.user_id,ma.module_id,		
case when (ma.audience_metadata->>'$.sessionDuration')::decimal > 0 
	and
	(ma.audience_metadata->'replayAttendedDuration')::decimal > 0
        	then 'onAttendLiveClassAndWatchRecordingReplay'
    when (ma.audience_metadata->'replayAttendedDuration')::decimal > 0 
	then 'onWatchRecordingReplay'
    else 'onAttendLiveClass'end as eventidentifier
    from module_audiences ma inner join modules m on m.module_id = ma.module_id
	and m.module_type = 2 and ma.completion_percentage >= par_newpercent and ma.completion_percentage < par_oldpercent
	and ma.audience_metadata is json;
		
        update public.module_audiences as ma
        set completion_percentage = 100, is_complete = true, completed_on = current_timestamp, updated_on = current_timestamp
        from t$tobeupdatedusers as u
            where u.userid = ma.user_id and u.moduleid = ma.module_id;
    else
        create temporary table t$toberecomputed
        (userid integer,
            moduleid integer,
            completionpercentage numeric(18, 0));
          insert into t$toberecomputed
         select ma.user_id,ma.module_id,
          case when (ma.audience_metadata->>'$.sessionDuration')::decimal  > 0
          then(
	(ma.audience_metadata->>'sessionAttendedDuration')::decimal+
	(ma.audience_metadata->'replayAttendedDuration')::decimal
	/ma.audience_metadata->'sessionDuration')*100
          else ma.completion_percentage
          end as newpercentage  from module_audiences ma 
	inner join modules m on m.module_id = ma.module_id and m.module_type = 2 and
	ma.completion_percentage > par_newpercent  and ma.audience_metadata is json;

			  
        update public.module_audiences as ma
        set completion_percentage = u.completionpercentage, is_complete = false, completed_on = null, updated_on = clock_timestamp()
        from t$toberecomputed as u
            where u.userid = ma.user_id and u.moduleid = ma.module_id and u.completionpercentage < par_newpercent;
        delete from public.leaderboard_log as flog
        using t$toberecomputed as u
            where (lower(event_identifier) = lower('onattendliveclass') or lower(event_identifier) = lower('onattendliveclassandwatchrecordingreplay') or lower(event_identifier) = lower('onwatchrecordingreplay')) and (u.userid = flog.user_id and u.moduleid = flog.event_entity_id and u.completionpercentage < par_newpercent);
    end if;
  
    select
        *
        from t$tobeupdatedusers;
   
    
    drop table if exists t$tobeupdatedusers;
   
    
    drop table if exists t$toberecomputed;
    
end;
$function$
;