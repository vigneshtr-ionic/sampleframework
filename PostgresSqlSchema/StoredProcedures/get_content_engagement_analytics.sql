CREATE OR REPLACE PROCEDURE public.get_content_engagement_analytics(IN par_startdate timestamp without time zone, IN par_enddate timestamp without time zone, IN par_userid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
/* start- dis-3717 fixed unit of date difference from ms to second */
declare
    var_alloweduseridsforadminaccesscount integer;
begin
    /* drop table if exists #tblalloweduserids */
    /* drop table if exists #tblactivitydata */
    /* drop table if exists #tblactivitydatamoduletype1 */
    /* drop table if exists #tblactivitydatamoduletype4 */
    /* drop table if exists #tblliveclassdata */
    /* drop table if exists #tblliveclassprograms */
    /* drop table if exists #tblmoocdata */
    create temporary table t$tblalloweduserids
    (user_id integer);
    var_alloweduseridsforadminaccesscount := (select
        count(user_id)
        from public.getalloweduseridsforadminaccess(par_userid));

    if var_alloweduseridsforadminaccesscount > 0 then
        insert into t$tblalloweduserids
        select
            user_id
            from public.getalloweduseridsforadminaccess(par_userid);
    end if;
    create temporary table t$tblactivitydata
    (activity_type_id integer,
        module_type integer,
        start_time timestamp without time zone,
        end_time timestamp without time zone,
        activity_id integer,
        activity_name varchar(1000),
        user_id integer,
        averagetimespent integer,
        is_complete numeric(1, 0));
    create temporary table t$tblactivitydatamoduletype1
    (activity_type_id integer,
        module_type integer,
        start_time timestamp without time zone,
        end_time timestamp without time zone,
        activity_id integer,
        activity_name varchar(1000),
        user_id integer,
        averagetimespent integer,
        is_complete numeric(1, 0));
    create temporary table t$tblactivitydatamoduletype4
    (activity_type_id integer,
        module_type integer,
        start_time timestamp without time zone,
        end_time timestamp without time zone,
        activity_id integer,
        activity_name varchar(1000),
        user_id integer,
        averagetimespent integer,
        is_complete numeric(1, 0));
    create temporary table t$tblliveclassdata
    (cumulative_time_spent integer,
        program_name varchar(300),
        is_complete numeric(1, 0),
        program_id integer,
        module_id integer,
        user_id integer);
    create temporary table t$tblliveclassprograms
    (program_id integer,
        program_name varchar(300));
    create temporary table t$tblmoocdata
    (cumulative_time_spent integer,
        partner_id integer,
        is_complete numeric(1, 0),
        partner_name varchar(500),
        module_id integer,
        user_id integer);
    insert into t$tblactivitydata
    select
        activity_type_id, module_type, start_time, end_time, activities.activity_id, activity_name, learner_activity_analytics.user_id, aws_sqlserver_ext.datediff('second', start_time::timestamp, end_time::timestamp) as averagetimespent, is_complete
        from public.modules
        inner join public.module_activities_mapping
            on modules.module_id = module_activities_mapping.module_id
        inner join public.activities
            on module_activities_mapping.activity_id = activities.activity_id
        inner join public.learner_activity_analytics
            on activities.activity_id = learner_activity_analytics.activity_id
        left outer join public.learner_activity_completion
            on learner_activity_analytics.activity_id = learner_activity_completion.activity_id and learner_activity_analytics.user_id = learner_activity_completion.user_id
        where module_type in (1, 4) and start_time >= par_startdate and start_time <= par_enddate and (var_alloweduseridsforadminaccesscount = 0 or learner_activity_analytics.user_id in (select
            user_id
            from t$tblalloweduserids));
    insert into t$tblactivitydatamoduletype1
    select
        *
        from t$tblactivitydata
        where module_type = 1;
    insert into t$tblactivitydatamoduletype4
    select
        *
        from t$tblactivitydata
        where module_type = 4;
    insert into t$tblliveclassdata
    select
        cumulative_time_spent, program_name, is_complete, programs.program_id, modules.module_id, user_id
        from public.module_audiences
        inner join public.modules
            on module_audiences.module_id = modules.module_id
        inner join public.skills
            on modules.skill_id = skills.skill_id
        inner join public.programs
            on skills.program_id = programs.program_id
        where module_type = 2 and completed_on >= par_startdate and completed_on <= par_enddate and (var_alloweduseridsforadminaccesscount = 0 or user_id in (select
            user_id
            from t$tblalloweduserids));
    insert into t$tblliveclassprograms
    select distinct
        program_id, program_name
        from t$tblliveclassdata;
    insert into t$tblmoocdata
    select
        cumulative_time_spent, mooc_partners.partner_id, is_complete, partner_name, modules.module_id, user_id
        from public.module_audiences
        inner join public.modules
            on module_audiences.module_id = modules.module_id
        inner join public.mooc_course_catalog
            on modules.module_lessonid = mooc_course_catalog.mooc_course_id
        inner join public.mooc_partners
            on mooc_course_catalog.partner_id = mooc_partners.partner_id
        where module_type = 3 and module_audiences.updated_on >= par_startdate and module_audiences.updated_on <= par_enddate and (var_alloweduseridsforadminaccesscount = 0 or user_id in (select
            user_id
            from t$tblalloweduserids));
    open p_refcur for
    select
        1 as moduletype, type_id as activitytype, type_name as activitytypename, coalesce(cast ((select
            avg(cast (averagetimespent as bigint))
            from t$tblactivitydatamoduletype1
            where activity_type_id = type_id) as double precision) / (60), 0) as averagetimespent, (select
            count(distinct activity_id)
            from t$tblactivitydatamoduletype1
            where activity_type_id = type_id) as numberofactivities, (select
            count(distinct user_id)
            from t$tblactivitydatamoduletype1
            where activity_type_id = type_id) as numberofenrolledusers, (case
            when (select
                count(distinct user_id)
                from t$tblactivitydatamoduletype1
                where activity_type_id = type_id) > 0 then (cast ((select
                count(distinct user_id)
                from t$tblactivitydatamoduletype1
                where activity_type_id = type_id and is_complete = 1) as double precision) / cast ((select
                count(distinct user_id)
                from t$tblactivitydatamoduletype1
                where activity_type_id = type_id) as double precision)) * 100
            else 0
        end) as completionratio, 0 as numberofmodules, null as programname, 0 as programid, null as partnername, 0 as partnerid
        from public.constants_activity_types
        where (select
            count(activity_type_id)
            from t$tblactivitydatamoduletype1) > 0
    union all
    select
        4 as moduletype, type_id as activitytype, type_name as activitytypename, coalesce(cast ((select
            avg(cast (averagetimespent as bigint))
            from t$tblactivitydatamoduletype4
            where activity_type_id = type_id) as double precision) / (60), 0) as averagetimespent, (select
            count(distinct activity_id)
            from t$tblactivitydatamoduletype4
            where activity_type_id = type_id) as numberofactivities, (select
            count(distinct user_id)
            from t$tblactivitydatamoduletype4
            where activity_type_id = type_id) as numberofenrolledusers, (case
            when (select
                count(distinct user_id)
                from t$tblactivitydatamoduletype4
                where activity_type_id = type_id) > 0 then (cast ((select
                count(distinct user_id)
                from t$tblactivitydatamoduletype4
                where activity_type_id = type_id and is_complete = 1) as double precision) / cast ((select
                count(distinct user_id)
                from t$tblactivitydatamoduletype4
                where activity_type_id = type_id) as double precision)) * 100
            else 0
        end) as completionratio, 0 as numberofmodules, null as programname, 0 as programid, null as partnername, 0 as partnerid
        from public.constants_activity_types
        where (select
            count(activity_type_id)
            from t$tblactivitydatamoduletype4) > 0
    union all
    select
        2 as moduletype, 0 as activitytype, null as activitytypename, coalesce((select
            avg(cast (cumulative_time_spent as double precision))
            from t$tblliveclassdata
            where program_id = t$tblliveclassprograms.program_id), 0) as averagetimespent, 0 as numberofactivities, (select
            count(distinct user_id)
            from t$tblliveclassdata
            where program_id = t$tblliveclassprograms.program_id) as numberofenrolledusers, (case
            when (select
                count(distinct user_id)
                from t$tblliveclassdata
                where program_id = t$tblliveclassprograms.program_id) > 0 then (cast ((select
                count(distinct user_id)
                from t$tblliveclassdata
                where program_id = t$tblliveclassprograms.program_id and is_complete = 1) as double precision) / cast ((select
                count(distinct user_id)
                from t$tblliveclassdata
                where program_id = t$tblliveclassprograms.program_id) as double precision)) * 100
            else 0
        end) as completionratio, (select
            count(distinct module_id)
            from t$tblliveclassdata
            where program_id = t$tblliveclassprograms.program_id) as numberofmodules, program_name as programname, program_id as programid, null as partnername, 0 as partnerid
        from t$tblliveclassprograms
    union all
    select
        3 as moduletype, 0 as activitytype, null as activitytypename, coalesce((select
            avg(cast (cumulative_time_spent as double precision))
            from t$tblmoocdata
            where partner_id = mooc_partners.partner_id), 0) as averagetimespent, 0 as numberofactivities, (select
            count(distinct user_id)
            from t$tblmoocdata
            where partner_id = mooc_partners.partner_id) as numberofenrolledusers, (case
            when (select
                count(distinct user_id)
                from t$tblmoocdata
                where partner_id = mooc_partners.partner_id) > 0 then (cast ((select
                count(distinct user_id)
                from t$tblmoocdata
                where partner_id = mooc_partners.partner_id and is_complete = 1) as double precision) / cast ((select
                count(distinct user_id)
                from t$tblmoocdata
                where partner_id = mooc_partners.partner_id) as double precision)) * 100
            else 0
        end) as completionratio, (select
            count(distinct module_id)
            from t$tblmoocdata
            where partner_id = mooc_partners.partner_id) as numberofmodules, null as programname, 0 as programid, partner_name as partnername, partner_id as partnerid
        from public.mooc_partners
        where (select
            count(partner_id)
            from t$tblmoocdata
            where partner_id = mooc_partners.partner_id) > 0;
    /*
    
    drop table if exists t$tblalloweduserids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblactivitydata;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblactivitydatamoduletype1;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblactivitydatamoduletype4;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblliveclassdata;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblliveclassprograms;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblmoocdata;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;