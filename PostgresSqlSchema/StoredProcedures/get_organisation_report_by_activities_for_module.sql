CREATE OR REPLACE PROCEDURE public.get_organisation_report_by_activities_for_module(IN par_managerid integer, IN par_managertypeid integer, IN par_reporteetype integer, IN par_moduleid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
begin
    /* if object_id('tempdb..#cteusermanager') is not null */
    /* drop table #cteusermanager */
    /* if object_id('tempdb..#ctemoduleaudiences') is not null */
    /* drop table #ctemoduleaudiences */
    /* if object_id('tempdb..#ctelearneractivitycompletion') is not null */
    /* drop table #ctelearneractivitycompletion */
    /* if object_id('tempdb..#ctelearneractivityanalytics') is not null */
    /* drop table #ctelearneractivityanalytics */
    create temporary table t$cteusermanager
    (user_id integer);
    create temporary table t$ctemoduleaudiences
    (module_id integer,
        user_id integer,
        completion_percentage double precision,
        is_complete numeric(1, 0));
    create temporary table t$ctelearneractivitycompletion
    (activity_id integer,
        user_id integer);
    create temporary table t$ctelearneractivityanalytics
    (activity_id integer,
        user_id integer);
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
            from t$cteusermanager) and module_id = par_moduleid;
    insert into t$ctelearneractivitycompletion
    select
        activity_id, user_id
        from public.learner_activity_completion
        where user_id in (select
            user_id
            from t$cteusermanager) and user_id in (select
            user_id
            from t$ctemoduleaudiences) and is_complete = 1;
    insert into t$ctelearneractivityanalytics
    select
        activity_id, user_id
        from public.learner_activity_analytics
        where user_id in (select
            user_id
            from t$cteusermanager) and user_id in (select
            user_id
            from t$ctemoduleaudiences);
    open p_refcur for
    select
        activities.activity_id as activityid, activity_name as activityname, activity_type_id as activitytypeid, (select
            count(distinct user_id)
            from t$ctemoduleaudiences) as usercount, (select
            count(distinct user_id)
            from t$ctelearneractivitycompletion
            where activity_id = activities.activity_id) as completioncount, (select
            count(distinct user_id)
            from t$ctelearneractivityanalytics
            where activity_id = activities.activity_id and user_id not in (select
                user_id
                from t$ctelearneractivitycompletion
                where activity_id = activities.activity_id)) as inprogresscount, (select
            count(distinct user_id)
            from t$ctemoduleaudiences
            where user_id not in (select
                user_id
                from t$ctelearneractivityanalytics
                where activity_id = activities.activity_id)) as notstartedcount
        from public.activities
        inner join public.module_activities_mapping
            on activities.activity_id = module_activities_mapping.activity_id
        where module_id = par_moduleid;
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
    /*
    
    drop table if exists t$ctelearneractivitycompletion;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$ctelearneractivityanalytics;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;