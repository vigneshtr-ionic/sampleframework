CREATE OR REPLACE PROCEDURE public.get_organisation_report_by_modules(IN par_managerid integer, IN par_managertypeid integer, IN par_reporteetype integer, IN par_skillid integer, IN par_iscomplete integer DEFAULT NULL::integer, IN par_isparticipation integer DEFAULT NULL::integer, IN par_startdate timestamp without time zone DEFAULT NULL::timestamp without time zone, IN par_enddate timestamp without time zone DEFAULT NULL::timestamp without time zone, INOUT p_refcur refcursor DEFAULT NULL::refcursor)
 LANGUAGE plpgsql
AS $procedure$
begin
    /* if object_id('tempdb..#cteusermanager') is not null */
    /* drop table #cteusermanager */
    /* if object_id('tempdb..#cteassesmentengagementdetails') is not null */
    /* drop table #cteassesmentengagementdetails */
    /* if object_id('tempdb..#ctemoduleaudiences') is not null */
    /* drop table #ctemoduleaudiences */
    /* if object_id('tempdb..#ctemodulehasassesmentsformanager') is not null */
    /* drop table #ctemodulehasassesmentsformanager */
    create temporary table t$cteusermanager
    (user_id integer);
    create temporary table t$cteassesmentengagementdetails
    (activity_id integer,
        module_id integer,
        usercount integer,
        passpercentage numeric(5, 2),
        averagescore numeric(5, 2));
    create temporary table t$ctemoduleaudiences
    (module_id integer,
        user_id integer,
        completion_percentage double precision,
        is_complete numeric(1, 0));
    create temporary table t$ctemodulehasassesmentsformanager
    (module_id integer,
        hasassesments integer);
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
        module_id, module_audiences.user_id, completion_percentage, is_complete
        from public.module_audiences
        inner join t$cteusermanager
            on module_audiences.user_id = t$cteusermanager.user_id
        where (par_startdate is null or completed_on >= par_startdate) and (par_enddate is null or completed_on <= par_enddate);
    insert into t$ctemodulehasassesmentsformanager
    select
        module_id,
        case
            when public.hasassesmentsformanager(par_managerid, par_managertypeid, par_reporteetype, null::integer, module_id::integer) = 1 then 1
            else 0
        end as hasassesments
        from (select distinct
            module_id
            from t$ctemoduleaudiences) as a;
    insert into t$cteassesmentengagementdetails
    select
        activity_id, (select
            module_id
            from public.module_activities_mapping
            where activity_id = outeractivities.activity_id
            limit 1) as module_id, (select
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
        m.module_id as moduleid, m.module_name as modulename, m.module_image_url as moduleimage, module_type as moduletype, skills.skill_id as skillid, skill_name as skillname, (select
            count(distinct user_id)
            from t$ctemoduleaudiences
            inner join public.modules
                on t$ctemoduleaudiences.module_id = modules.module_id
            where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and t$ctemoduleaudiences.module_id = m.module_id) as usercount, (select
            count(user_id)
            from (select distinct
                t$ctemoduleaudiences.user_id
                from t$ctemoduleaudiences
                inner join public.modules
                    on t$ctemoduleaudiences.module_id = modules.module_id
                inner join public.module_activities_mapping
                    on t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
                inner join public.learner_activity_analytics
                    on module_activities_mapping.activity_id = learner_activity_analytics.activity_id and t$ctemoduleaudiences.user_id = learner_activity_analytics.user_id
                where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_id = m.module_id and modules.module_type = 1
            union
            select distinct
                user_id
                from t$ctemoduleaudiences
                inner join public.modules
                    on t$ctemoduleaudiences.module_id = modules.module_id
                where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_type in (2, 3) and modules.module_id = m.module_id and t$ctemoduleaudiences.completion_percentage > 0
            union
            select distinct
                user_id
                from t$ctemoduleaudiences
                inner join public.modules
                    on t$ctemoduleaudiences.module_id = modules.module_id
                where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_type = 4 and modules.module_id = m.module_id and t$ctemoduleaudiences.is_complete = 1) as a) as participationcount, (select
            count(distinct user_id)
            from t$ctemoduleaudiences
            inner join public.modules
                on t$ctemoduleaudiences.module_id = modules.module_id and is_complete = 1
            where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_id = m.module_id) as completioncount,
        case
            when hasassesments = 1 then (select
                count(distinct activities.activity_id)
                from public.activities
                inner join public.module_activities_mapping
                    on activities.activity_id = module_activities_mapping.activity_id
                inner join t$ctemoduleaudiences
                    on module_activities_mapping.module_id = t$ctemoduleaudiences.module_id
                inner join public.modules
                    on t$ctemoduleaudiences.module_id = modules.module_id
                where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_id = m.module_id and ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%'))))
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
                    where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_id = m.module_id and ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3))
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
                    where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_id = m.module_id and (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%'))) as a), 0)
            else 0
        end as assesmentusercount,
        case
            when hasassesments = 1 then coalesce((select
                cast (sum(usercount * passpercentage) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
                from t$cteassesmentengagementdetails
                where module_id = m.module_id), 0)
            else 0
        end as passpercentage,
        case
            when hasassesments = 1 then coalesce((select
                cast (sum(usercount * averagescore) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
                from t$cteassesmentengagementdetails
                where module_id = m.module_id), 0)
            else 0
        end as averagescore
        from public.modules as m
        inner join public.skills
            on m.skill_id = skills.skill_id
        inner join t$ctemodulehasassesmentsformanager
            on m.module_id = t$ctemodulehasassesmentsformanager.module_id
        where m.skill_id = coalesce(par_skillid, m.skill_id) and (m.module_state in (2, 4) or (m.module_type = 4 and m.module_state in (2, 3)) or (m.module_type = 2 and m.module_state = 1)) and ((par_isparticipation is null) or (par_isparticipation = 1 and module_type = 1 and exists (select
            activity_id
            from public.learner_activity_analytics
            where activity_id in (select
                activity_id
                from public.module_activities_mapping
                where module_id = m.module_id) and user_id in (select
                user_id
                from t$ctemoduleaudiences))) or (par_isparticipation = 1 and module_type in (2, 3, 4) and exists (select
            module_id
            from t$ctemoduleaudiences
            where module_id = m.module_id and completion_percentage > 0))) and ((par_iscomplete is null) or (par_iscomplete = 1 and exists (select
            module_id
            from t$ctemoduleaudiences
            where module_id = m.module_id and is_complete = 1)))
        order by m.module_name nulls first;
    /*
    
    drop table if exists t$cteusermanager;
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
    
    drop table if exists t$ctemoduleaudiences;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$ctemodulehasassesmentsformanager;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;