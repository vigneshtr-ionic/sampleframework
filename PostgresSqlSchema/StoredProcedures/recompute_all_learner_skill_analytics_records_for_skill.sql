CREATE OR REPLACE PROCEDURE public.recompute_all_learner_skill_analytics_records_for_skill(IN par_skillid integer)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_skillactivitycount integer;
begin
    create temporary table t$tblskillmoduleids
    (moduleid integer);
    insert into t$tblskillmoduleids
    select
        module_id
        from public.modules
        where skill_id = par_skillid;
    var_skillactivitycount := (select
        count(*)
        from public.module_activities_mapping
        join t$tblskillmoduleids
            on module_activities_mapping.module_id = t$tblskillmoduleids.moduleid);
    create temporary table t$learnerskillmoduleanalyticsdetail
    (userid integer,
        modulecount integer,
        completedmodulecount integer);
    create temporary table t$learnerskillactivityanalyticsdetail
    (userid integer,
        activitycount integer,
        completedactivitycount integer);
    insert into t$learnerskillmoduleanalyticsdetail
    select
        user_id, count(1), count(case
            when is_complete = 1 then 1
            else null
        end)
        from public.module_audiences
        join t$tblskillmoduleids
            on module_audiences.module_id = t$tblskillmoduleids.moduleid
        group by user_id;
    insert into t$learnerskillactivityanalyticsdetail
    select
        user_id, var_skillactivitycount, coalesce(sum(completed_activities), 0)
        from public.learner_module_summary
        join t$tblskillmoduleids
            on learner_module_summary.module_id = t$tblskillmoduleids.moduleid
        group by user_id;
    update public.learner_skill_analytics as lsa
    set completed_modules_count = t$learnerskillmoduleanalyticsdetail.completedmodulecount, completed_modules_percentage =
    case
        when t$learnerskillmoduleanalyticsdetail.modulecount = 0 then 0
        else (cast (t$learnerskillmoduleanalyticsdetail.completedmodulecount as numeric(18, 2)) * 100 / t$learnerskillmoduleanalyticsdetail.modulecount)
    end, updated_on = timezone('utc', current_timestamp(6))
    from t$learnerskillmoduleanalyticsdetail
        where lsa.user_id = t$learnerskillmoduleanalyticsdetail.userid and lsa.skill_id = par_skillid;
    update public.learner_skill_analytics as lsa
    set completed_activities_count = t$learnerskillactivityanalyticsdetail.completedactivitycount, completed_activities_percentage =
    case
        when t$learnerskillactivityanalyticsdetail.activitycount = 0 then 0
        else (cast (t$learnerskillactivityanalyticsdetail.completedactivitycount as numeric(18, 2)) * 100 / t$learnerskillactivityanalyticsdetail.activitycount)
    end, updated_on = timezone('utc', current_timestamp(6))
    from t$learnerskillactivityanalyticsdetail
        where lsa.user_id = t$learnerskillactivityanalyticsdetail.userid and lsa.skill_id = par_skillid;
    /*
    
    drop table if exists t$tblskillmoduleids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$learnerskillmoduleanalyticsdetail;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$learnerskillactivityanalyticsdetail;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;