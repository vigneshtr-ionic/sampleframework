CREATE OR REPLACE PROCEDURE public.getorganisationreportbyudf(IN par_managerid integer, IN par_managertypeid integer, IN par_reporteetype integer, IN par_fieldid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
/* -- end of script 1 */
begin
    /* drop table if exists #cteusermanager */
    /* drop table if exists #cteusermetadatausers */
    /* drop table if exists #cteuserdefinedfields */
    /* drop table if exists #cteuserdefinedfieldswithuserids */
    /* drop table if exists #ctemoduleidsforuserdefinedfields */
    /* drop table if exists #ctemoduleengagementdetails */
    /* drop table if exists #cteassesmentengagementdetails */
    /* drop table if exists #cteactivityidsforuserdefinedfields */
    /* drop table if exists #ctemodulecountsforuserdefinedfields */
    create temporary table t$cteusermanager
    (user_id integer);
    create temporary table t$cteusermetadatausers
    (user_id integer,
        field_id integer,
        field_value varchar(300));
    create temporary table t$cteuserdefinedfields
    (fieldid integer,
        fieldname varchar(300),
        fieldtype varchar(100),
        listid integer,
        fieldvalue varchar(300));
    create temporary table t$cteuserdefinedfieldswithuserids
    (fieldid integer,
        fieldname varchar(300),
        fieldtype varchar(100),
        listid integer,
        fieldvalue varchar(300),
        userids text);
    create temporary table t$ctemoduleidsforuserdefinedfields
    (module_id integer,
        fieldid integer,
        userids text,
        fieldvalue varchar(300));
    create temporary table t$ctemodulecountsforuserdefinedfields
    (module_id integer,
        fieldid integer,
        fieldvalue varchar(300),
        usercount integer,
        participationcount numeric(5, 2),
        completioncount numeric(5, 2));
    create temporary table t$ctemoduleengagementdetails
    (module_id integer,
        fieldid integer,
        fieldvalue varchar(300),
        usercount integer,
        participationpercentage numeric(5, 2),
        completionpercentage numeric(5, 2));
    create temporary table t$cteassesmentengagementdetails
    (activity_id integer,
        fieldid integer,
        fieldvalue varchar(300),
        usercount integer,
        passpercentage numeric(5, 2),
        averagescore numeric(5, 2));
    create temporary table t$cteactivityidsforuserdefinedfields
    (activity_id integer,
        fieldid integer,
        userids text,
        fieldvalue varchar(300));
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
    insert into t$cteusermetadatausers
    select
        user_id, field_id, field_value
        from public.user_meta_data
        where user_id in (select
            user_id
            from t$cteusermanager) and field_id = par_fieldid;
    insert into t$cteuserdefinedfields
    select distinct
        t$cteusermetadatausers.field_id as fieldid, organisation_meta_data_definitions.field_name as fieldname, organisation_meta_data_definitions.field_type as fieldtype, null::int as listid, t$cteusermetadatausers.field_value as fieldvalue
        from public.organisation_meta_data_definitions
        inner join t$cteusermetadatausers
            on organisation_meta_data_definitions.field_id = t$cteusermetadatausers.field_id
        where lower(lower(field_type)) = lower('string')
    union
    select distinct
        organisation_meta_data_definitions.field_id, organisation_meta_data_definitions.field_name as fieldname, organisation_meta_data_definitions.field_type as fieldtype, user_defined_fields_list_master.list_item_id as listid, list_item_value as field_value
        from public.organisation_meta_data_definitions
        inner join t$cteusermetadatausers
            on organisation_meta_data_definitions.field_id = t$cteusermetadatausers.field_id
        inner join public.user_defined_fields_list_master
            on t$cteusermetadatausers.field_id = user_defined_fields_list_master.field_id and t$cteusermetadatausers.field_value = cast (list_item_id as varchar(300));
    insert into t$cteuserdefinedfieldswithuserids
    select
        fieldid, fieldname, fieldtype, listid, fieldvalue, (overlay((select
            regexp_replace(xmlagg(xmlforest (txml.colxml1 as "colxml1"))::text, '</*colxml(\d+)>', '', 'g')
            from (select distinct
                ',' || cast (user_id as varchar(50)) as colxml1
                from t$cteusermetadatausers
                where field_id = t$cteuserdefinedfields.fieldid and lower(field_value) = lower((case
                    when lower(lower(fieldtype)) = lower('string') then fieldvalue
                    else cast (listid as varchar(300))
                end))) as txml) placing '' from 1 for 1)) as userids
        from t$cteuserdefinedfields;
    insert into t$ctemoduleidsforuserdefinedfields
    select distinct
        module_id, fieldid, userids, fieldvalue
        from t$cteuserdefinedfieldswithuserids
        cross join (select
            module_id, value
            from string_split(userids, ',')
            inner join public.module_audiences
                on value = user_id) as a;
    insert into t$ctemodulecountsforuserdefinedfields
    select
        t$ctemoduleidsforuserdefinedfields.module_id, fieldid, fieldvalue, (select
            count(distinct user_id)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and user_id in (select
                value
                from string_split(userids, ','))) as usercount, (case
            when outermodules.module_type = 1 then cast ((select
                count(distinct module_audiences.user_id)
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                inner join public.module_activities_mapping
                    on module_audiences.module_id = module_activities_mapping.module_id
                inner join public.learner_activity_analytics
                    on module_activities_mapping.activity_id = learner_activity_analytics.activity_id and module_audiences.user_id = learner_activity_analytics.user_id
                where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_type = 1 and module_audiences.user_id in (select
                    value
                    from string_split(userids, ','))) as numeric(5, 2))
            when outermodules.module_type = 2 or outermodules.module_type = 3 then cast ((select
                count(distinct user_id)
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_type in (2, 3) and module_audiences.completion_percentage > 0 and user_id in (select
                    value
                    from string_split(userids, ','))) as numeric(5, 2))
            when outermodules.module_type = 4 then cast ((select
                count(distinct user_id)
                from public.module_audiences
                inner join public.modules
                    on module_audiences.module_id = modules.module_id
                where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and modules.module_type = 4 and module_audiences.is_complete = 1 and user_id in (select
                    value
                    from string_split(userids, ','))) as numeric(5, 2))
        end) as participationcount, cast ((select
            count(distinct user_id)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            where modules.module_id = outermodules.module_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and is_complete = 1 and user_id in (select
                value
                from string_split(userids, ','))) as numeric(5, 2)) as completioncount
        from t$ctemoduleidsforuserdefinedfields
        inner join public.modules as outermodules
            on t$ctemoduleidsforuserdefinedfields.module_id = outermodules.module_id
        where (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1));
    insert into t$ctemoduleengagementdetails
    select
        t$ctemodulecountsforuserdefinedfields.module_id, fieldid, fieldvalue, usercount, participationcount / coalesce(usercount, 1) * 100 as participationpercentage, completioncount / coalesce(usercount, 1) * 100 as completionpercentage
        from t$ctemodulecountsforuserdefinedfields;
    insert into t$cteactivityidsforuserdefinedfields
    select distinct
        activities.activity_id, fieldid, userids, fieldvalue
        from t$ctemoduleidsforuserdefinedfields
        inner join public.modules
            on t$ctemoduleidsforuserdefinedfields.module_id = modules.module_id
        inner join public.module_activities_mapping
            on t$ctemoduleidsforuserdefinedfields.module_id = module_activities_mapping.module_id
        inner join public.activities
            on module_activities_mapping.activity_id = activities.activity_id
        where ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%'))) and (module_state in (2, 4) or (module_type = 4 and module_state in (2, 3)) or (module_type = 2 and module_state = 1));
    insert into t$cteassesmentengagementdetails
    select
        activity_id, fieldid, fieldvalue, (select
            count(distinct learner_activity_analytics.user_id)
            from public.learner_activity_analytics
            where activity_id = outeractivities.activity_id and user_id in (select
                value
                from string_split(userids, ','))) as usercount, (cast ((select
            count(userid)
            from public.activityscores_view
            where activityid = outeractivities.activity_id and lower(result) = lower('pass') and userid in (select
                value
                from string_split(userids, ','))) as numeric(5, 2)) / coalesce((nullif((select
            count(distinct learner_activity_analytics.user_id)
            from public.learner_activity_analytics
            where activity_id = outeractivities.activity_id and user_id in (select
                value
                from string_split(userids, ','))), 0)), 1) * 100) as passpercentage, (select
            avg(userscorepercentage)
            from public.activityscores_view
            where activityid = outeractivities.activity_id and userid in (select
                user_id
                from t$cteusermanager)) as averagescore
        from t$cteactivityidsforuserdefinedfields as outeractivities;
    open p_refcur for
    select
        fieldname, fieldvalue, listid, (select
            count(distinct item)
            from public.util_splitstring(userids, ',')) as usercount, (select
            count(distinct skill_id)
            from public.skill_users_mapping
            where user_id in (select
                value
                from string_split(userids, ',')) and exists (select
                module_id
                from public.modules
                where modules.skill_id = skill_users_mapping.skill_id and (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)))) as skillcount, (select
            count(distinct modules.module_id)
            from public.module_audiences
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and user_id in (select
                value
                from string_split(userids, ','))) as modulecount, (select
            count(distinct journey_users.journey_id)
            from public.journey_users
            inner join public.learner_journeys
                on journey_users.journey_id = learner_journeys.journey_id
            where learner_journeys.journey_type = 1 and user_id in (select
                value
                from string_split(userids, ','))) as journeycount, coalesce((select
            cast (sum(usercount * participationpercentage) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
            from t$ctemoduleengagementdetails
            where t$ctemoduleengagementdetails.fieldid = t$cteuserdefinedfieldswithuserids.fieldid and lower(t$ctemoduleengagementdetails.fieldvalue) = lower(t$cteuserdefinedfieldswithuserids.fieldvalue)), 0) as participationpercentage, coalesce((select
            cast (sum(usercount * completionpercentage) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
            from t$ctemoduleengagementdetails
            where t$ctemoduleengagementdetails.fieldid = t$cteuserdefinedfieldswithuserids.fieldid and lower(t$ctemoduleengagementdetails.fieldvalue) = lower(t$cteuserdefinedfieldswithuserids.fieldvalue)), 0) as completionpercentage, (select
            count(distinct activities.activity_id)
            from public.activities
            inner join public.module_activities_mapping
                on activities.activity_id = module_activities_mapping.activity_id
            inner join public.module_audiences
                on module_activities_mapping.module_id = module_audiences.module_id
            inner join public.modules
                on module_audiences.module_id = modules.module_id
            where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%'))) and user_id in (select
                value
                from string_split(userids, ','))) as assesmentcount, coalesce((select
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
                where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and ((activity_type_id = 2 and public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3)) and module_audiences.user_id in (select
                    value
                    from string_split(userids, ','))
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
                where (modules.module_state in (2, 4) or (modules.module_type = 4 and modules.module_state in (2, 3)) or (modules.module_type = 2 and modules.module_state = 1)) and (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%')) and module_audiences.user_id in (select
                    value
                    from string_split(userids, ','))) as a), 0) as assesmentusercount, coalesce((select
            cast (sum(usercount * passpercentage) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
            from t$cteassesmentengagementdetails
            where t$cteassesmentengagementdetails.fieldid = t$cteuserdefinedfieldswithuserids.fieldid and lower(t$cteassesmentengagementdetails.fieldvalue) = lower(t$cteuserdefinedfieldswithuserids.fieldvalue)), 0) as passpercentage, coalesce((select
            cast (sum(usercount * averagescore) / coalesce(nullif(sum(usercount), 0), 1) as numeric(5, 2))
            from t$cteassesmentengagementdetails
            where t$cteassesmentengagementdetails.fieldid = t$cteuserdefinedfieldswithuserids.fieldid and lower(t$cteassesmentengagementdetails.fieldvalue) = lower(t$cteuserdefinedfieldswithuserids.fieldvalue)), 0) as averagescore
        from t$cteuserdefinedfieldswithuserids
        order by fieldvalue nulls first;
    /*
    
    drop table if exists t$cteusermanager;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$cteusermetadatausers;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$cteuserdefinedfields;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$cteuserdefinedfieldswithuserids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$ctemoduleidsforuserdefinedfields;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$ctemodulecountsforuserdefinedfields;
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
    
    drop table if exists t$cteactivityidsforuserdefinedfields;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;