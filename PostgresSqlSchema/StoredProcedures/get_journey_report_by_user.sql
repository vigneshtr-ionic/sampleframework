CREATE OR REPLACE PROCEDURE public.get_journey_report_by_user(IN par_journeyid integer, IN par_takecount integer DEFAULT 0, IN par_skipcount integer DEFAULT 0, INOUT par_totalusercount integer DEFAULT NULL::integer, INOUT p_refcur refcursor DEFAULT NULL::refcursor)
 LANGUAGE plpgsql
AS $procedure$
begin
    /* set statistics time on */
    /* set statistics io on */
    /* if object_id('tempdb..#tbluserids') is not null drop table #tbluserids */
    /* if object_id('tempdb..#tbljourneymoduleids') is not null drop table #tbljourneymoduleids */
    /* if object_id('tempdb..#tblactivityscoresview') is not null drop table #tblactivityscoresview */
    /* if object_id('tempdb..#tbludfdetails') is not null drop table #tbludfdetails */
    /* declare @journeyid int = 21 */
    /* if object_id('tempdb..#tbluserids') is not null */
    /* drop table #tbluserids */
    /* if object_id('tempdb..#tbludfdetails') is not null */
    /* drop table #tbludfdetails */
    /* if object_id('tempdb..#tblactivityscoresview') is not null */
    /* drop table #tblactivityscoresview */
    create temporary table t$tbluserdetail
    (user_id integer);
    create temporary table t$tbljourneymoduleids
    (module_id integer);
    create temporary table t$tblactivityscoresview
    (activityid integer,
        userid integer,
        userscorepercentage numeric(18, 0),
        result varchar(20));
    create temporary table t$tbltempresults
    (userid integer,
        journeymodulecount integer,
        skillcount integer,
        modulecount integer,
        participationcount integer,
        completioncount integer,
        assesmentcount integer,
        assesmentusercount integer,
        passcount integer,
        averagescore integer);

    if par_takecount > 0 then
        insert into t$tbluserdetail
        select
            users.user_id
            from public.journey_users
            join public.users
                on journey_users.user_id = users.user_id
            where journey_id = par_journeyid
            order by users.user_id nulls first
            offset (par_skipcount) limit (par_takecount);
    else
        insert into t$tbluserdetail
        select
            users.user_id
            from public.journey_users
            join public.users
                on journey_users.user_id = users.user_id
            where journey_id = par_journeyid
            order by users.user_id nulls first;
    end if;
    insert into t$tbljourneymoduleids
    select distinct
        module_id
        from public.journey_modules as jm
        where jm.journey_id = par_journeyid and order_no != 0 and order_no is not null;
    par_totalusercount := (select
        count(user_id)
        from public.journey_users
        where journey_id = par_journeyid);
    insert into t$tblactivityscoresview
    select
        *
        from public.activityscores_view
        where userid in (select
            user_id
            from t$tbluserdetail);
    insert into t$tbltempresults
    select
        t$tbluserdetail.user_id as userid, (select
            count(*)
            from t$tbljourneymoduleids) as journeymodulecount, (select
            count(distinct skill_id)
            from public.skill_users_mapping
            where user_id = user_id and exists (select
                m.module_id
                from public.modules as m
                where m.module_id in (select
                    *
                    from t$tbljourneymoduleids) and m.skill_id = skill_users_mapping.skill_id and (m.module_state in (2, 4) or (m.module_type = 4 and m.module_state in (2, 3)) or (m.module_type = 2 and m.module_state = 1)))) as skillcount, (select
            count(distinct module_audiences.module_id)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            where module_audiences.module_id in (select
                *
                from t$tbljourneymoduleids) and user_id = t$tbluserdetail.user_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1))) as modulecount, (select
            count(module_id)
            from (select distinct
                module_audiences.module_id
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                inner join public.module_activities_mapping
                    on module_audiences.module_id = module_activities_mapping.module_id
                inner join public.learner_activity_analytics
                    on module_activities_mapping.activity_id = learner_activity_analytics.activity_id and module_audiences.user_id = learner_activity_analytics.user_id
                where module_audiences.module_id in (select
                    *
                    from t$tbljourneymoduleids) and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_type = 1 and module_audiences.user_id = t$tbluserdetail.user_id
            union
            select distinct
                module_audiences.module_id
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                where module_audiences.module_id in (select
                    *
                    from t$tbljourneymoduleids) and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_type in (2, 3) and module_audiences.completion_percentage > 0 and user_id = t$tbluserdetail.user_id
            union
            select distinct
                module_audiences.module_id
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                where module_audiences.module_id in (select
                    *
                    from t$tbljourneymoduleids) and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_type = 4 and module_audiences.is_complete = 1 and user_id = t$tbluserdetail.user_id) as a) as participationcount, (select
            count(distinct module_audiences.module_id)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id and is_complete = 1
            where module_audiences.module_id in (select
                *
                from t$tbljourneymoduleids) and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and user_id = t$tbluserdetail.user_id) as completioncount, (select
            count(distinct activities.activity_id)
            from public.activities
            inner join public.module_activities_mapping
                on activities.activity_id = module_activities_mapping.activity_id
            inner join public.module_audiences
                on module_activities_mapping.module_id = module_audiences.module_id
            inner join public.modules
                on module_audiences.module_id = modules.module_id and module_audiences.user_id = t$tbluserdetail.user_id
            where user_id = t$tbluserdetail.user_id and module_audiences.module_id in (select
                *
                from t$tbljourneymoduleids) and ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%')))) as assesmentcount, 1 as assesmentusercount, coalesce((select
            count(distinct module_activities_mapping.activity_id)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            inner join public.module_activities_mapping
                on module_audiences.module_id = module_activities_mapping.module_id
            inner join t$tblactivityscoresview
                on module_activities_mapping.activity_id = t$tblactivityscoresview.activityid and module_audiences.user_id = t$tblactivityscoresview.userid
            where module_audiences.module_id in (select
                *
                from t$tbljourneymoduleids) and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and lower(t$tblactivityscoresview.result) = lower('pass') and module_audiences.user_id = t$tbluserdetail.user_id), 0) as passcount, coalesce((select
            avg(userscorepercentage)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            inner join public.module_activities_mapping
                on module_audiences.module_id = module_activities_mapping.module_id
            inner join t$tblactivityscoresview
                on module_activities_mapping.activity_id = t$tblactivityscoresview.activityid and module_audiences.user_id = t$tblactivityscoresview.userid
            where module_audiences.module_id in (select
                *
                from t$tbljourneymoduleids) and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and module_audiences.user_id = t$tbluserdetail.user_id), 0) as averagescore
        from t$tbluserdetail
        order by t$tbluserdetail.user_id nulls first;
    open p_refcur for
    select
        userid, users.user_name as username, users.display_name as userfullname, journeymodulecount, skillcount, modulecount,
        case
            when modulecount > 0 then cast (((cast (participationcount as double precision) / cast (modulecount as double precision)) * 100) as numeric(18, 2))
            else 0
        end as participationcount,
        case
            when modulecount > 0 then cast (((cast (completioncount as double precision) / cast (modulecount as double precision)) * 100) as numeric(18, 2))
            else 0
        end as completioncount, assesmentcount, assesmentusercount,
        case
            when assesmentcount > 0 then cast ((cast (passcount as double precision) / cast (assesmentcount as double precision)) * 100 as numeric(18, 2))
            else 0
        end as passcount, averagescore
        from t$tbltempresults
        inner join public.users
            on users.user_id = t$tbltempresults.userid;
    /*
    
    drop table if exists t$tbluserdetail;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tbljourneymoduleids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblactivityscoresview;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tbltempresults;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;