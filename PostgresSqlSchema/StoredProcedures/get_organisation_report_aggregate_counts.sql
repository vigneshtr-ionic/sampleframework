CREATE OR REPLACE PROCEDURE public.get_organisation_report_aggregate_counts(IN par_managerid integer, IN par_managertypeid integer, IN par_reporteetype integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
begin
    /* if object_id('tempdb..#cteusermanager') is not null */
    /* drop table #cteusermanager */
    /* if object_id('tempdb..#ctemoduleengagementdetails') is not null */
    /* drop table #ctemoduleengagementdetails */
    /* if object_id('tempdb..#cteassesmentengagementdetails') is not null */
    /* drop table #cteassesmentengagementdetails */
    create temporary table t$cteusermanager
    (user_id integer);
    create temporary table t$ctemoduleengagementdetails
    (module_id integer,
        usercount integer,
        participationpercentage numeric(5, 2),
        completionpercentage numeric(5, 2));
    create temporary table t$cteassesmentengagementdetails
    (activity_id integer,
        usercount integer,
        passpercentage numeric(5, 2),
        averagescore numeric(5, 2));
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
    insert into t$ctemoduleengagementdetails
    select
        module_id, (select
            count(distinct user_id)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            where modules.module_id = outermodules.module_id and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and user_id in (select
                user_id
                from t$cteusermanager)) as usercount, (case
            when outermodules.module_type = 1 then cast ((select
                count(distinct module_audiences.user_id)
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                inner join public.module_activities_mapping
                    on module_audiences.module_id = module_activities_mapping.module_id
                inner join public.learner_activity_analytics
                    on module_activities_mapping.activity_id = learner_activity_analytics.activity_id and module_audiences.user_id = learner_activity_analytics.user_id
                where modules.module_id = outermodules.module_id and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and modules.module_type = 1 and module_audiences.user_id in (select
                    user_id
                    from t$cteusermanager)) as numeric(5, 2)) / coalesce((nullif((select
                count(distinct user_id)
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and user_id in (select
                    user_id
                    from t$cteusermanager)), 0)), 1) * 100
            when outermodules.module_type = 2 or outermodules.module_type = 3 then cast ((select
                count(distinct user_id)
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and modules.module_type in (2, 3) and module_audiences.completion_percentage > 0 and user_id in (select
                    user_id
                    from t$cteusermanager)) as numeric(5, 2)) / coalesce((nullif((select
                count(distinct user_id)
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and user_id in (select
                    user_id
                    from t$cteusermanager)), 0)), 1) * 100
            when outermodules.module_type = 4 then cast ((select
                count(distinct user_id)
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and modules.module_type = 4 and module_audiences.is_complete = 1 and user_id in (select
                    user_id
                    from t$cteusermanager)) as numeric(5, 2)) / coalesce((nullif((select
                count(distinct user_id)
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and user_id in (select
                    user_id
                    from t$cteusermanager)), 0)), 1) * 100
        end) as participationpercentage, (cast ((select
            count(distinct user_id)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            where modules.module_id = outermodules.module_id and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and is_complete = 1 and user_id in (select
                user_id
                from t$cteusermanager)) as numeric(5, 2)) / coalesce((nullif((select
            count(distinct user_id)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            where modules.module_id = outermodules.module_id and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and user_id in (select
                user_id
                from t$cteusermanager)), 0)), 1) * 100) as completionpercentage
        from public.modules as outermodules
        where module_id in (select
            module_id
            from public.module_audiences
            where user_id in (select
                user_id
                from t$cteusermanager)) and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1));
    insert into t$cteassesmentengagementdetails
    select
        activity_id, (select
            count(distinct learner_activity_analytics.user_id)
            from public.learner_activity_analytics
            where activity_id = outeractivities.activity_id and user_id in (select
                user_id
                from t$cteusermanager)) as usercount, (cast ((select
            count(userid)
            from public.activityscores_view
            where activityid = outeractivities.activity_id and lower(result) = lower('pass') and userid in (select
                user_id
                from t$cteusermanager)) as numeric(5, 2)) / coalesce((nullif((select
            count(distinct learner_activity_analytics.user_id)
            from public.learner_activity_analytics
            where activity_id = outeractivities.activity_id and user_id in (select
                user_id
                from t$cteusermanager)), 0)), 1) * 100) as passpercentage, (select
            avg(userscorepercentage)
            from public.activityscores_view
            where activityid = outeractivities.activity_id and userid in (select
                user_id
                from t$cteusermanager)) as averagescore
        from public.activities as outeractivities
        where activity_id in (select
            activity_id
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            inner join public.module_activities_mapping
                on module_audiences.module_id = module_activities_mapping.module_id
            where (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and module_audiences.user_id in (select
                user_id
                from t$cteusermanager)) and ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(outeractivities.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%')));
    open p_refcur for
    select
        (select
            count(distinct skill_id)
            from public.skill_users_mapping
            where user_id in (select
                user_id
                from t$cteusermanager) and exists (select
                module_id
                from public.modules
                where modules.skill_id = skill_users_mapping.skill_id and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)))) as skillcount, (select
            count(distinct module_audiences.module_id)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            where (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and user_id in (select
                user_id
                from t$cteusermanager)) as modulecount, (select
            count(distinct journey_users.journey_id)
            from public.journey_users
            inner join public.learner_journeys
                on journey_users.journey_id = learner_journeys.journey_id
            where learner_journeys.journey_type = 1 and user_id in (select
                user_id
                from t$cteusermanager)) as journeycount, (select
            count(distinct user_id)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            where (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and user_id in (select
                user_id
                from t$cteusermanager)) as moduleuserscount, coalesce((select
            cast (sum(usercount * participationpercentage) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
            from t$ctemoduleengagementdetails), 0) as moduleparticipationpercentage, coalesce((select
            cast (sum(usercount * completionpercentage) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
            from t$ctemoduleengagementdetails), 0) as modulecompletionpercentage, (select
            count(distinct activities.activity_id)
            from public.activities
            inner join public.module_activities_mapping
                on activities.activity_id = module_activities_mapping.activity_id
            inner join public.module_audiences
                on module_activities_mapping.module_id = module_audiences.module_id
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            where (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%'))) and user_id in (select
                user_id
                from t$cteusermanager)) as assesmentcount, coalesce((select
            count(user_id)
            from (select distinct
                module_audiences.user_id
                from public.activities
                inner join public.module_activities_mapping
                    on activities.activity_id = module_activities_mapping.activity_id
                inner join public.learner_activity_analytics
                    on activities.activity_id = learner_activity_analytics.activity_id
                inner join public.module_audiences
                    on module_activities_mapping.module_id = module_audiences.module_id and learner_activity_analytics.user_id = module_audiences.user_id
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                where (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3)) and module_audiences.user_id in (select
                    user_id
                    from t$cteusermanager)
            union
            select distinct
                module_audiences.user_id
                from public.activities
                inner join public.module_activities_mapping
                    on activities.activity_id = module_activities_mapping.activity_id
                inner join public.learner_activity_analytics
                    on activities.activity_id = learner_activity_analytics.activity_id
                inner join public.module_audiences
                    on module_activities_mapping.module_id = module_audiences.module_id and learner_activity_analytics.user_id = module_audiences.user_id
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                where (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1)) and (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%')) and module_audiences.user_id in (select
                    user_id
                    from t$cteusermanager)) as a), 0) as assesmentusercount, coalesce((select
            cast (sum(usercount * passpercentage) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
            from t$cteassesmentengagementdetails), 0) as assesmentpasspercentage, coalesce((select
            cast (sum(usercount * averagescore) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
            from t$cteassesmentengagementdetails), 0) as assesmentaveragescore;
    /*
    
    drop table if exists t$cteusermanager;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$ctemoduleengagementdetails;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$cteassesmentengagementdetails;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;