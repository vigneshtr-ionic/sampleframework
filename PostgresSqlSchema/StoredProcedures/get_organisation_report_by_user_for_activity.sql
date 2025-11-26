CREATE OR REPLACE PROCEDURE public.get_organisation_report_by_user_for_activity(IN par_managerid integer, IN par_managertypeid integer, IN par_reporteetype integer, IN par_activityid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
begin
    /* if object_id('tempdb..#cteusermanager') is not null */
    /* drop table #cteusermanager */
    /* if object_id('tempdb..#ctemoduleaudiences') is not null */
    /* drop table #ctemoduleaudiences */
    /* drop table if exists #cteusermanager */
    /* drop table if exists #ctemoduleaudiences */
    create temporary table t$cteusermanager
    (user_id integer);
    create temporary table t$ctemoduleaudiences
    (user_id integer);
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
    select distinct
        user_id
        from public.module_audiences
        inner join public.module_activities_mapping
            on module_audiences.module_id = module_activities_mapping.module_id
        where user_id in (select
            user_id
            from t$cteusermanager) and activity_id = par_activityid;
    open p_refcur for
    select
        users.user_id as userid, users.user_name as username, users.display_name as userfullname, (select
            min(start_time)
            from public.learner_activity_analytics
            where activity_id = par_activityid and user_id = users.user_id) as activitystartdate, (case
            when exists (select
                is_complete
                from public.learner_activity_completion
                where activity_id = par_activityid and user_id = users.user_id and is_complete = 1) then (select
                max(end_time)
                from public.learner_activity_analytics
                where activity_id = par_activityid and user_id = users.user_id)
            else null
        end) as activityenddate, (select
            userscorepercentage
            from public.activityscores_view
            where activityid = par_activityid and userid = users.user_id) as activityscore, (select
            result
            from public.activityscores_view
            where activityid = par_activityid and userid = users.user_id) as activityresult, aws_sqlserver_ext.tomsbit((case
            when exists (select
                is_complete
                from public.learner_activity_completion
                where activity_id = par_activityid and user_id = users.user_id and is_complete = 1) then 1
            else 0
        end)) as isactivitycompleted
        from public.users
        where user_id in (select
            user_id
            from t$ctemoduleaudiences)
        order by user_id nulls first;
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