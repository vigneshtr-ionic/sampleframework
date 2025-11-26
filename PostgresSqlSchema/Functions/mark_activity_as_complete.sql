CREATE OR REPLACE FUNCTION public.mark_activity_as_complete(par_activityid integer, par_moduleid integer, par_userid integer)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
declare
    var_moduletype integer default (select
        moduletype
        from t$modulerecord
        limit 1);
    var_skillid integer default (select
        skillid
        from t$modulerecord
        limit 1);
    var_activitycount integer default (select
        activitycount
        from t$modulerecord
        limit 1);
    var_completedactivitiescount integer default (select
        count(distinct groupid)
        from t$completedactivities);
    var_availableactivitiescount integer default (select
        count(distinct groupid)
        from t$availableactivities);
    var_mandatoryactivitiescount integer default (select
        count(distinct groupid)
        from t$mandatoryactivities);
    var_completedmandatoryactivitescount integer default (select
        count(distinct groupid)
        from t$completedmandatoryactivites);

DECLARE
	var_module_state integer;

declare
    sql$rowcount bigint;
    var_activitycompletionrowsaffectedcount integer default 0;
    var_modulesummaryrowsaffectedcount integer default 0;
    var_skillanalyticsrowsaffectedcount integer default 0;
	var_esignaturetype integer := 1;-- selfpacedModule
   
begin
    /* activity completion update or insert -- */
    update public.learner_activity_completion
    set is_complete = 1, updated_on = timezone('utc', current_timestamp(6)), completed_on = timezone('utc', current_timestamp(6))
        where activity_id = par_activityid and user_id = par_userid;
    get diagnostics sql$rowcount = row_count;
    select
        sql$rowcount
        into var_activitycompletionrowsaffectedcount;

    if var_activitycompletionrowsaffectedcount = 0 then
        insert into public.learner_activity_completion (activity_id, user_id, is_complete, completion_metadata, completed_on, cumulative_time_spent, updated_on)
        values (par_activityid, par_userid, 1, '', timezone('utc', current_timestamp(6)), 0, timezone('utc', current_timestamp(6)));
        /* #end activity completion insert -- */
    end if;
    /* learner module summary update or insert -- */
    update public.learner_module_summary
    set updated_on = timezone('utc', current_timestamp(6)), completed_activities = (completed_activities + 1)
        where module_id = par_moduleid and user_id = par_userid;
    get diagnostics sql$rowcount = row_count;
    select
        sql$rowcount
        into var_modulesummaryrowsaffectedcount;

    if var_modulesummaryrowsaffectedcount = 0 then
        insert into public.learner_module_summary (module_id, user_id, completed_activities, updated_on)
        values (par_moduleid, par_userid, 1, timezone('utc', current_timestamp(6)));
    end if;
    /* #end learner module summary check and insert -- */
    /* learner_skill_analytics check and insert -- */
    create temporary table t$modulerecord
    (moduleid integer,
        skillid integer,
        moduletype integer,
        activitycount integer,
		modulestate integer);
     insert into t$modulerecord
    	select module_id,skill_id,module_type,(select count(distinct mapping_meta_data->'groupId'),module_state from module_activities_mapping where module_id = par_moduleid) from modules where module_id = par_moduleid;
    
	select
        module_state
        into var_module_state
        from t$modulerecord
        limit 1;

    if (var_moduletype = 1) then
        /* // commenting this as part of dis-7130 */
        /* -- # learner_skill_analytics update or insert -- */
        /* update learner_skill_analytics set completed_activities_count = completed_activities_count + 1, */
        /* completed_activities_percentage = (cast(completed_activities_count + 1  as decimal(18,2))/ @activitycount)*100, */
        /* updated_on = getutcdate() */
        /* where skill_id = @skillid and user_id = @userid */
        /* select @skillanalyticsrowsaffectedcount = @@rowcount; */
        /* if @skillanalyticsrowsaffectedcount = 0 */
        /* begin */
        /* insert into learner_skill_analytics */
        /* (skill_id,user_id,completed_activities_count,cumulative_time_spent,completed_activities_percentage,updated_on) values */
        /* (@skillid,@userid,1,0,(cast(1  as decimal(18,2))/@activitycount) * 100,getutcdate()) */
        /* end */
        /* -- #end learner_skill_analytics check and insert -- */
        /* learner module completion -- */
        create temporary table t$completedactivities
        (activityid integer,
            groupid text);
        create temporary table t$availableactivities
        (activityid integer,
            groupid text);
        create temporary table t$completedmandatoryactivites
        (activityid integer,
            groupid text);
        create temporary table t$mandatoryactivities
        (activityid integer,
            groupid text);

		create temporary table t$esignaturerequired
		(
		    moduleid integer,         
		    userid integer,            
		    isrequired bit,        
		    auditid uuid               
		);

          insert into t$completedactivities
        			select maa.activity_id,mapping_meta_data->>'groupId' from module_activities_mapping maa
        			join learner_activity_completion lac on maa.activity_id = lac.activity_id
        			and lac.user_id =par_userid
        			join activities a on maa.activity_id = a.activity_id
        			where maa.module_id =par_moduleid;
          insert into t$completedmandatoryactivites
        			select maa.activity_id,mapping_meta_data->>'groupId' from module_activities_mapping maa
        			join learner_activity_completion lac on maa.activity_id = lac.activity_id
        			and lac.user_id =par_userid
        			join activities a on maa.activity_id = a.activity_id
        			where maa.module_id = par_moduleid and a.is_mandatory = 1;
        
         insert into t$mandatoryactivities
        			select maa.activity_id,mapping_meta_data->>'groupId' from module_activities_mapping maa
        			join activities a on maa.activity_id = a.activity_id
        			where maa.module_id = par_moduleid and a.is_mandatory = 1;
			  
      	insert into t$availableactivities
        			select maa.activity_id,mapping_meta_data->>'groupId' from module_activities_mapping maa
        			join activities a on maa.activity_id = a.activity_id
        			where maa.module_id = par_moduleid;

		insert into t$esignaturerequired
					select em.entity_id AS moduleid, el.learner_id AS userid,
					case 
				        when el.learner_timestamp is null then 1 
				        else 0 
				    end as isrequired,
    				el.id as auditid
					from e_signature_entity_mappings em
					join e_signature_audit_logs el on el.e_signature_mapping_id = em.id and el.signature_id = em.signature_id
					join modules m on em.entity_id = m.module_id and em.entity_type = var_esignaturetype and m.module_type = var_moduletype
					where em.entity_id = par_moduleid and el.learner_id = par_userid;

		declare var_isesignature bit = (select coalesce(isrequired,0) from t$esignaturerequired);

		-- If any reopened occurs in any activity (quiz), we are clearing the e-signature
		update e_signature_audit_logs ea
		set learner_timestamp = null
		from t$esignaturerequired act
		where act.userid = ea.learner_id 
		  and act.auditid = ea.id
		  and not (var_mandatoryactivitiescount <= var_completedmandatoryactivitescount);
		  and (var_module_state = 2 OR var_module_state = 4) -- 2 is Published and 4 is Re-Published 

        if exists (select
            activityid
            from t$mandatoryactivities
            where not exists (select
                1
                from t$completedmandatoryactivites
                where lower(t$completedmandatoryactivites.groupid) = lower(t$mandatoryactivities.groupid))) then
            update public.module_audiences
            set completion_percentage = cast ((cast (var_completedmandatoryactivitescount as numeric(18, 2)) / var_mandatoryactivitiescount) * 100 as numeric(18, 2)), updated_on = timezone('utc', current_timestamp(6))
                where module_id = par_moduleid and user_id = par_userid;
        else
            /* updating time spent -- */
            update public.module_audiences
            set cumulative_time_spent = (select
                select
                case
                -- similar to RecomputeSelfPacedModuleProgressWithCompletion SP
                    when sum(aws_sqlserver_ext.datediff('second', la.start_time::timestamp, la.end_time::timestamp)) / 60 = 0 then 1
                    else sum(aws_sqlserver_ext.datediff('second', la.start_time::timestamp, la.end_time::timestamp)) / 60
                end
                from public.module_activities_mapping as maa, public.learner_activity_analytics as la
                where maa.activity_id = la.activity_id and la.user_id = par_userid and maa.module_id = par_moduleid), updated_on = timezone('utc', current_timestamp(6))
                where module_id = par_moduleid and user_id = par_userid;
            /* all mandatory activities are completed and module not marked as completed -- */

            if exists (select
                1
                from public.module_audiences
                where module_id = par_moduleid and user_id = par_userid and is_complete = 0) then
                update public.module_audiences
                set completion_percentage = cast ((cast (var_completedmandatoryactivitescount as numeric(18, 2)) / var_mandatoryactivitiescount * 100) as numeric(18, 2)), is_complete = case when var_isesignature = 1 then 0 else 1 end , completed_on = case when var_isesignature = 1 then null else timezone('utc', current_timestamp(6)) end, updated_on = timezone('utc', current_timestamp(6))
                    where module_id = par_moduleid and user_id = par_userid;
                /* updating completed module count in skill analytics -- */
                update public.learner_skill_analytics
                set completed_modules_count = completed_modules_count + 1, completed_modules_percentage = (cast (completed_modules_count + 1 as numeric(18, 2)) / (select
                    count(*)
                    from public.module_audiences as ma
                    join public.modules as m
                        on ma.module_id = m.module_id
                    join public.learner_skill_analytics as lsa
                        on m.skill_id = lsa.skill_id and lsa.user_id = par_userid
                    where m.skill_id = var_skillid and ma.user_id = par_userid) * 100), updated_on = timezone('utc', current_timestamp(6))
                    where skill_id = var_skillid and user_id = par_userid;
            else
                update public.module_audiences
                set completion_percentage = cast ((cast (var_completedmandatoryactivitescount as numeric(18, 2)) / var_mandatoryactivitiescount * 100) as numeric(18, 2)), updated_on = timezone('utc', current_timestamp(6))
                    where module_id = par_moduleid and user_id = par_userid;
                update public.learner_skill_analytics
                set completed_modules_count = completed_modules_count + 1, completed_modules_percentage = (cast (completed_modules_count + 1 as numeric(18, 2)) / (select
                    count(*)
                    from public.module_audiences as ma
                    join public.modules as m
                        on ma.module_id = m.module_id
                    join public.learner_skill_analytics as lsa
                        on m.skill_id = lsa.skill_id and lsa.user_id = par_userid
                    where m.skill_id = var_skillid and ma.user_id = par_userid) * 100), updated_on = timezone('utc', current_timestamp(6))
                    where skill_id = var_skillid and user_id = par_userid;
            end if;
        end if;
    end if;
    
    
    drop table if exists t$modulerecord;
   
    
    drop table if exists t$completedactivities;
  
    
    drop table if exists t$availableactivities;
  
    drop table if exists t$completedmandatoryactivites;
    
    
    drop table if exists t$mandatoryactivities;
  
end;
$function$
;