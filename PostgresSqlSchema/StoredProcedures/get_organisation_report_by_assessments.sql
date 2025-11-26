CREATE OR REPLACE PROCEDURE public.get_organisation_report_by_assessments(IN par_managerid integer, IN par_managertypeid integer, IN par_reporteetype integer, IN par_result character varying DEFAULT NULL::character varying, INOUT p_refcur refcursor DEFAULT NULL::refcursor)
 LANGUAGE plpgsql
AS $procedure$
begin
    /* if object_id('tempdb..#cteusermanager') is not null */
    /* drop table #cteusermanager */
    /* if object_id('tempdb..#ctemoduleaudiences') is not null */
    /* drop table #ctemoduleaudiences */
    create temporary table t$cteusermanager
    (user_id integer);
    create temporary table t$ctemoduleaudiences
    (module_id integer,
        user_id integer,
        completion_percentage double precision,
        is_complete numeric(1, 0));
    with recursive cteusermanager
    as (select
        user_managers.user_id
        from public.user_managers
        inner join public.users
            on user_managers.user_id = users.user_id
        where manager_id = par_managerid and manager_type_id = par_managertypeid and user_status in (1, 3)
    union all
    select
        user_managers.user_id
        from public.user_managers
        inner join cteusermanager
            on user_managers.manager_id = cteusermanager.user_id
        inner join public.users
            on user_managers.user_id = users.user_id
        where user_managers.manager_id != par_managerid and manager_type_id = par_managertypeid and par_reporteetype = 2 and user_status in (1, 3))
    insert into t$cteusermanager
    select
        *
        from cteusermanager;
    insert into t$ctemoduleaudiences
    select
        module_id, user_id, completion_percentage, is_complete
        from public.module_audiences
        where user_id in (select
            user_id
            from t$cteusermanager);
    open p_refcur for
    select
        activities.activity_id as activityid, activity_name as activityname, module_name as modulename, skill_name as skillname, (select
            count(distinct user_id)
            from t$ctemoduleaudiences
            inner join public.modules
                on t$ctemoduleaudiences.module_id = modules.module_id
            inner join public.module_activities_mapping
                on t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
            where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and t$ctemoduleaudiences.module_id = m.module_id and module_activities_mapping.activity_id = activities.activity_id) as usercount, (select
            count(distinct learner_activity_analytics.user_id)
            from public.learner_activity_analytics
            inner join t$ctemoduleaudiences
                on learner_activity_analytics.user_id = t$ctemoduleaudiences.user_id
            where activity_id = activities.activity_id) as attemptcount, (select
            count(distinct t$ctemoduleaudiences.user_id)
            from t$ctemoduleaudiences
            inner join public.modules
                on t$ctemoduleaudiences.module_id = modules.module_id
            inner join public.module_activities_mapping
                on t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
            inner join public.activityscores_view
                on module_activities_mapping.activity_id = activityscores_view.activityid and t$ctemoduleaudiences.user_id = activityscores_view.userid
            where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_id = m.module_id and lower(activityscores_view.result) = lower('pass') and module_activities_mapping.activity_id = activities.activity_id) as passcount, coalesce((select
            avg(userscorepercentage) as userscorepercentage
            from t$ctemoduleaudiences
            inner join public.modules
                on t$ctemoduleaudiences.module_id = modules.module_id
            inner join public.module_activities_mapping
                on t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
            inner join public.activityscores_view
                on module_activities_mapping.activity_id = activityscores_view.activityid and t$ctemoduleaudiences.user_id = activityscores_view.userid
            where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_id = m.module_id and module_activities_mapping.activity_id = activities.activity_id and module_activities_mapping.activity_id = activities.activity_id), 0) as averagescore
        from public.activities
        inner join public.module_activities_mapping
            on activities.activity_id = module_activities_mapping.activity_id
        inner join public.modules as m
            on module_activities_mapping.module_id = m.module_id
        inner join public.skills
            on m.skill_id = skills.skill_id
        where activities.activity_id in (select
            activity_id
            from t$ctemoduleaudiences
            inner join public.modules
                on t$ctemoduleaudiences.module_id = modules.module_id
            inner join public.module_activities_mapping
                on t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
            where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and t$ctemoduleaudiences.user_id in (select
                user_id
                from t$cteusermanager) and ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%')))) and ((par_result is null) or (lower(par_result) = lower('pass') and exists (select
            activityid
            from public.activityscores_view
            where activityid = activities.activity_id and lower(result) = lower('pass') and userid in (select
                user_id
                from t$cteusermanager))))
        order by activity_name nulls first;
    /*
    
    drop table if exists t$cteusermanager;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$ctemoduleaudiences;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;