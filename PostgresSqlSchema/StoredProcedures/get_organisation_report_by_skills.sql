CREATE OR REPLACE PROCEDURE public.get_organisation_report_by_skills(IN par_managerid integer, IN par_managertypeid integer, IN par_reporteetype integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
begin
    /* if object_id('tempdb..#cteusermanager') is not null */
    /* drop table #cteusermanager */
    /* if object_id('tempdb..#ctemoduleengagementdetails') is not null */
    /* drop table #ctemoduleengagementdetails */
    /* if object_id('tempdb..#cteassesmentengagementdetails') is not null */
    /* drop table #cteassesmentengagementdetails */
    /* if object_id('tempdb..#ctemappedskillids') is not null */
    /* drop table #ctemappedskillids */
    /* if object_id('tempdb..#ctemoduleaudiences') is not null */
    /* drop table #ctemoduleaudiences */
    create temporary table t$cteusermanager
    (user_id integer);
    create temporary table t$ctemoduleengagementdetails
    (module_id integer,
        skill_id integer,
        usercount integer,
        participationpercentage numeric(5, 2),
        completionpercentage numeric(5, 2));
    create temporary table t$cteassesmentengagementdetails
    (activity_id integer,
        skill_id integer,
        usercount integer,
        passpercentage numeric(5, 2),
        averagescore numeric(5, 2));
    create temporary table t$ctemappedskillids
    (skill_id integer,
        hasassesments integer,
        moduleids text);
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
    insert into t$ctemappedskillids
    select
        skill_id,
        case
            when public.hasassesmentsformanager(par_managerid, par_managertypeid, par_reporteetype, skill_users_mapping.skill_id, null::integer) = 1 then 1
            else 0
        end as hasassesments, (overlay((select
            regexp_replace(xmlagg(xmlforest (txml.colxml1 as "colxml1"))::text, '</*colxml(\d+)>', '', 'g')
            from (select
                ',' || cast (module_id as varchar(50)) as colxml1
                from public.modules
                where modules.skill_id = skill_users_mapping.skill_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1))) as txml) placing '' from 1 for 1)) as moduleids
        from public.skill_users_mapping
        where user_id in (select
            user_id
            from t$cteusermanager)
        group by skill_id;
    insert into t$ctemoduleaudiences
    select
        module_id, user_id, completion_percentage, is_complete
        from public.module_audiences
        where user_id in (select
            user_id
            from t$cteusermanager);
    insert into t$ctemoduleengagementdetails
    select
        module_id, skill_id, (select
            count(distinct user_id)
            from t$ctemoduleaudiences
            inner join public.modules
                on t$ctemoduleaudiences.module_id = modules.module_id
            where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and user_id in (select
                user_id
                from t$cteusermanager)) as usercount, (case
            when outermodules.module_type = 1 then cast ((select
                count(distinct t$ctemoduleaudiences.user_id)
                from t$ctemoduleaudiences
                inner join public.modules
                    on t$ctemoduleaudiences.module_id = modules.module_id
                inner join public.module_activities_mapping
                    on t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
                inner join public.learner_activity_analytics
                    on module_activities_mapping.activity_id = learner_activity_analytics.activity_id and t$ctemoduleaudiences.user_id = learner_activity_analytics.user_id
                where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_type = 1 and t$ctemoduleaudiences.user_id in (select
                    user_id
                    from t$cteusermanager)) as numeric(5, 2)) / coalesce((nullif((select
                count(distinct user_id)
                from t$ctemoduleaudiences
                inner join public.modules
                    on t$ctemoduleaudiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and user_id in (select
                    user_id
                    from t$cteusermanager)), 0)), 1) * 100
            when outermodules.module_type = 2 or outermodules.module_type = 3 then cast ((select
                count(distinct user_id)
                from t$ctemoduleaudiences
                inner join public.modules
                    on t$ctemoduleaudiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_type in (2, 3) and t$ctemoduleaudiences.completion_percentage > 0 and user_id in (select
                    user_id
                    from t$cteusermanager)) as numeric(5, 2)) / coalesce((nullif((select
                count(distinct user_id)
                from t$ctemoduleaudiences
                inner join public.modules
                    on t$ctemoduleaudiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and user_id in (select
                    user_id
                    from t$cteusermanager)), 0)), 1) * 100
            when outermodules.module_type = 4 then cast ((select
                count(distinct user_id)
                from t$ctemoduleaudiences
                inner join public.modules
                    on t$ctemoduleaudiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_type = 4 and t$ctemoduleaudiences.is_complete = 1 and user_id in (select
                    user_id
                    from t$cteusermanager)) as numeric(5, 2)) / coalesce((nullif((select
                count(distinct user_id)
                from t$ctemoduleaudiences
                inner join public.modules
                    on t$ctemoduleaudiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and user_id in (select
                    user_id
                    from t$cteusermanager)), 0)), 1) * 100
        end) as participationpercentage, (cast ((select
            count(distinct user_id)
            from t$ctemoduleaudiences
            inner join public.modules
                on t$ctemoduleaudiences.module_id = modules.module_id
            where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and is_complete = 1 and user_id in (select
                user_id
                from t$cteusermanager)) as numeric(5, 2)) / coalesce((nullif((select
            count(distinct user_id)
            from t$ctemoduleaudiences
            inner join public.modules
                on t$ctemoduleaudiences.module_id = modules.module_id
            where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and user_id in (select
                user_id
                from t$cteusermanager)), 0)), 1) * 100) as completionpercentage
        from public.modules as outermodules
        where module_id in (select
            module_id
            from t$ctemoduleaudiences
            where user_id in (select
                user_id
                from t$cteusermanager)) and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1));
    insert into t$cteassesmentengagementdetails
    select
        activity_id, (select
            skill_id
            from public.modules
            where module_id in (select
                module_id
                from public.module_activities_mapping
                where activity_id = outeractivities.activity_id)
            limit 1) as skill_id, (select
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
            activityid
            from t$ctemoduleaudiences
            inner join public.modules
                on t$ctemoduleaudiences.module_id = modules.module_id
            inner join public.module_activities_mapping
                on t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
            inner join public.activityscores_view
                on module_activities_mapping.activity_id = activityscores_view.activityid and t$ctemoduleaudiences.user_id = activityscores_view.userid
            where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and t$ctemoduleaudiences.user_id in (select
                user_id
                from t$cteusermanager));
    open p_refcur for
    select
        skills.skill_id as skillid, skill_name as skillname, (select
            count(distinct modules.module_id)
            from public.modules
            inner join t$ctemoduleaudiences
                on modules.module_id = t$ctemoduleaudiences.module_id
            where skill_id = skills.skill_id and user_id in (select
                user_id
                from t$cteusermanager) and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1))) as modulecount, (select
            count(distinct user_id)
            from public.skills as subskill
            inner join public.modules
                on skills.skill_id = modules.skill_id
            inner join t$ctemoduleaudiences
                on modules.module_id = t$ctemoduleaudiences.module_id
            where subskill.skill_id = skills.skill_id and t$ctemoduleaudiences.user_id in (select
                user_id
                from t$cteusermanager) and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1))) as usercount, coalesce((select
            cast (sum(usercount * participationpercentage) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
            from t$ctemoduleengagementdetails
            where skill_id = skills.skill_id), 0) as participationpercentage, coalesce((select
            cast (sum(usercount * completionpercentage) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
            from t$ctemoduleengagementdetails
            where skill_id = skills.skill_id), 0) as completionpercentage,
        case
            when hasassesments = 1 then (select
                count(distinct activities.activity_id)
                from public.activities
                inner join public.module_activities_mapping
                    on activities.activity_id = module_activities_mapping.activity_id
                inner join public.modules
                    on module_activities_mapping.module_id = modules.module_id
                inner join t$ctemoduleaudiences
                    on modules.module_id = t$ctemoduleaudiences.module_id
                where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and skill_id = skills.skill_id and ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%'))))
            else 0
        end as assesmentcount,
        case
            when hasassesments = 1 then coalesce((select
                count(user_id)
                from (select distinct
                    t$ctemoduleaudiences.user_id
                    from public.activities
                    inner join public.module_activities_mapping
                        on activities.activity_id = module_activities_mapping.activity_id
                    inner join public.learner_activity_analytics
                        on activities.activity_id = learner_activity_analytics.activity_id
                    inner join t$ctemoduleaudiences
                        on module_activities_mapping.module_id = t$ctemoduleaudiences.module_id and learner_activity_analytics.user_id = t$ctemoduleaudiences.user_id
                    inner join public.modules
                        on t$ctemoduleaudiences.module_id = modules.module_id
                    where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and skill_id = skills.skill_id and ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3))
                union
                select distinct
                    t$ctemoduleaudiences.user_id
                    from public.activities
                    inner join public.module_activities_mapping
                        on activities.activity_id = module_activities_mapping.activity_id
                    inner join public.learner_activity_analytics
                        on activities.activity_id = learner_activity_analytics.activity_id
                    inner join t$ctemoduleaudiences
                        on module_activities_mapping.module_id = t$ctemoduleaudiences.module_id and learner_activity_analytics.user_id = t$ctemoduleaudiences.user_id
                    inner join public.modules
                        on t$ctemoduleaudiences.module_id = modules.module_id
                    where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and skill_id = skills.skill_id and (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%'))) as a), 0)
            else 0
        end as assesmentusercount,
        case
            when hasassesments = 1 then coalesce((select
                cast (sum(usercount * passpercentage) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
                from t$cteassesmentengagementdetails
                where skill_id = skills.skill_id), 0)
            else 0
        end as passpercentage,
        case
            when hasassesments = 1 then coalesce((select
                cast (sum(usercount * averagescore) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
                from t$cteassesmentengagementdetails
                where skill_id = skills.skill_id), 0)
            else 0
        end as averagescore
        from public.skills
        inner join t$ctemappedskillids
            on skills.skill_id = t$ctemappedskillids.skill_id
        where moduleids is not null
        order by skill_name nulls first;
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
    /*
    
    drop table if exists t$ctemappedskillids;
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