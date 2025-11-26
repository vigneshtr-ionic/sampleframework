CREATE OR REPLACE FUNCTION public.mark_module_completion_for_user(par_moduleid integer, par_userid integer, par_completiondate timestamp without time zone DEFAULT NULL::timestamp without time zone)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
declare
    var_activityid integer;
    var_activitycount integer default 0;
    var_completedon timestamp without time zone default coalesce(par_completiondate, timezone('utc', current_timestamp(6)));
    var_totalestimateddurationforactivities integer default 0;
    var_documentactivitytype integer default 1;
    var_videoactivitytype integer default 8;
    db_cursor cursor for
    select
        activity_id
        from public.module_activities_mapping
        where module_id = par_moduleid;
    var_accessedon timestamp without time zone;
    var_starttime timestamp without time zone;
    var_estimatedduration integer;
    var_activitytype integer;
    var_volume integer;
    var_metadata text;
    var_pageno integer;
    var_durationperpage integer;
begin
    open db_cursor;
    fetch next from db_cursor into var_activityid;

    while (case found::int
        when 0 then - 1
        else 0
    end) = 0 loop
        var_metadata := null;
        select
            estimated_duration, activity_type_id, activity_volume
            into var_estimatedduration, var_activitytype, var_volume
            from public.activities
            where activity_id = var_activityid;
        var_totalestimateddurationforactivities := var_totalestimateddurationforactivities + var_estimatedduration;
        var_accessedon := coalesce(par_completiondate, timezone('utc', current_timestamp(6)));
        var_starttime := var_accessedon + (- var_estimatedduration::numeric || ' second')::interval;

        if (var_activitytype = var_documentactivitytype) then
            create temporary table sourcetable$markmodulecompletionforuser
            (duration integer);
            var_durationperpage := (var_estimatedduration * 1000) / var_volume;
            var_pageno := 1;

            while (var_pageno <= var_volume) loop
                insert into sourcetable$markmodulecompletionforuser
                values (var_durationperpage);
                var_pageno := (var_pageno + 1)::int;
            end loop;
            select
                ('[' || string_agg(cast (duration as text), ',') || ']')::json
                into var_metadata
                from sourcetable$markmodulecompletionforuser;
            delete from sourcetable$markmodulecompletionforuser;
            drop table if exists sourcetable$markmodulecompletionforuser;
        else
            if (var_activitytype = var_videoactivitytype) then
                var_metadata := ('[{"start":0,"end":' || (cast (var_estimatedduration * 1000 as text)) || '}]')::json;
            end if;
        end if;
        /* insert into learner_activity_analytics */
        insert into public.learner_activity_analytics (user_id, activity_id, start_time, end_time, meta_data, updated_on, is_accessed_online)
        values (par_userid, var_activityid, var_starttime, var_accessedon, var_metadata, var_accessedon, 1);
        /* insert into learner_activity_completion */
        insert into public.learner_activity_completion (activity_id, user_id, completion_metadata, is_complete, completed_on, cumulative_time_spent, updated_on)
        values (var_activityid, par_userid, '', 1, var_completedon, 0, timezone('utc', current_timestamp(6)));
        fetch next from db_cursor into var_activityid;
    end loop;
    close db_cursor;
     update module_audiences
        set is_complete = 1,
          updated_on = current_timestamp,
          completed_on = par_completiondate,
          started_on = var_starttime,
          completion_percentage = 100,
          cumulative_time_spent = (var_totalestimateddurationforactivities / 60),
          audience_metadata= jsonb_set(audience_metadata,'{isTrainerCompletion}',true)
        where module_id = par_moduleid
          and user_id = par_userid;
    
end;
$function$
;