CREATE OR REPLACE FUNCTION public.get_organisation_report_by_udf(par_managerid integer, par_managertypeid integer, par_reporteetype integer, par_fieldid integer)
 RETURNS TABLE(fieldname integer, fieldvalue text, listid integer, usercount integer, skillcount integer, modulecount integer, journeycount integer, participationpercentage numeric, completionpercentage numeric, assesmentcount integer, assesmentusercount integer, passpercentage numeric, averagescore numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
  
    CREATE TEMPORARY TABLE t$cteusermanager
    (user_id INTEGER);
    CREATE TEMPORARY TABLE t$cteusermetadatausers
    (user_id INTEGER,
        field_id INTEGER,
        field_value VARCHAR(300));
    CREATE TEMPORARY TABLE t$cteuserdefinedfields
    (fieldid INTEGER,
        fieldname VARCHAR(300),
        fieldtype VARCHAR(100),
        listid INTEGER,
        fieldvalue VARCHAR(300));
    CREATE TEMPORARY TABLE t$cteuserdefinedfieldswithuserids
    (fieldid INTEGER,
        fieldname VARCHAR(300),
        fieldtype VARCHAR(100),
        listid INTEGER,
        fieldvalue VARCHAR(300),
        userids TEXT);
    CREATE TEMPORARY TABLE t$ctemoduleidsforuserdefinedfields
    (module_id INTEGER,
        fieldid INTEGER,
        userids TEXT,
        fieldvalue VARCHAR(300));
    CREATE TEMPORARY TABLE t$ctemodulecountsforuserdefinedfields
    (module_id INTEGER,
        fieldid INTEGER,
        fieldvalue VARCHAR(300),
        usercount INTEGER,
        participationcount NUMERIC(5, 2),
        completioncount NUMERIC(5, 2));
    CREATE TEMPORARY TABLE t$ctemoduleengagementdetails
    (module_id INTEGER,
        fieldid INTEGER,
        fieldvalue VARCHAR(300),
        usercount INTEGER,
        participationpercentage NUMERIC(5, 2),
        completionpercentage NUMERIC(5, 2));
    CREATE TEMPORARY TABLE t$cteassesmentengagementdetails
    (activity_id INTEGER,
        fieldid INTEGER,
        fieldvalue VARCHAR(300),
        usercount INTEGER,
        passpercentage NUMERIC(5, 2),
        averagescore NUMERIC(5, 2));
    CREATE TEMPORARY TABLE t$cteactivityidsforuserdefinedfields
    (activity_id INTEGER,
        fieldid INTEGER,
        userids TEXT,
        fieldvalue VARCHAR(300));
    WITH RECURSIVE cteusermanager
    AS (SELECT
        user_managers.user_id
        FROM public.user_managers
        INNER JOIN public.users
            ON user_managers.user_id = users.user_id
        WHERE manager_id = par_managerId AND manager_type_id = par_managerTypeId AND user_status IN (1, 3)
    UNION ALL
    SELECT
        user_managers.user_id
        FROM public.user_managers
        INNER JOIN cteusermanager
            ON user_managers.manager_id = cteusermanager.user_id
        INNER JOIN public.users
            ON user_managers.user_id = users.user_id
        WHERE user_managers.manager_id != par_managerId AND manager_type_id = par_managerTypeId AND par_reporteeType = 2 AND user_status IN (1, 3))
    INSERT INTO t$cteusermanager
    SELECT
        *
        FROM cteusermanager;
    INSERT INTO t$cteusermetadatausers
    SELECT
        user_id, field_id, field_value
        FROM public.user_meta_data
        WHERE user_id IN (SELECT
            user_id
            FROM t$cteusermanager) AND field_id = par_fieldId;
    INSERT INTO t$cteuserdefinedfields
    SELECT DISTINCT
        t$cteusermetadatausers.field_id AS fieldid, organisation_meta_data_definitions.field_name AS fieldname, organisation_meta_data_definitions.field_type AS fieldtype, NULL AS listid, t$cteusermetadatausers.field_value AS fieldvalue
        FROM public.organisation_meta_data_definitions
        INNER JOIN t$cteusermetadatausers
            ON organisation_meta_data_definitions.field_id = t$cteusermetadatausers.field_id
        WHERE LOWER(LOWER(field_type)) = LOWER('string')
    UNION
    SELECT DISTINCT
        organisation_meta_data_definitions.field_id, organisation_meta_data_definitions.field_name AS fieldname, organisation_meta_data_definitions.field_type AS fieldtype, user_defined_fields_list_master.list_item_id AS listid, list_item_value AS field_value
        FROM public.organisation_meta_data_definitions
        INNER JOIN t$cteusermetadatausers
            ON organisation_meta_data_definitions.field_id = t$cteusermetadatausers.field_id
        INNER JOIN public.user_defined_fields_list_master
            ON t$cteusermetadatausers.field_id = user_defined_fields_list_master.field_id AND t$cteusermetadatausers.field_value = CAST (list_item_id AS VARCHAR(300));
    INSERT INTO t$cteuserdefinedfieldswithuserids
    SELECT
        fieldid, fieldname, fieldtype, listid, fieldvalue, (OVERLAY((SELECT
            regexp_replace(XMLAGG(XMLFOREST (txml.colxml1 AS "colxml1"))::TEXT, '</*colxml(\d+)>', '', 'g')
            FROM (SELECT DISTINCT
                ',' || CAST (user_id AS VARCHAR(50)) AS colxml1
                FROM t$cteusermetadatausers
                WHERE field_id = t$cteuserdefinedfields.fieldid AND LOWER(field_value) = LOWER((CASE
                    WHEN LOWER(LOWER(fieldtype)) = LOWER('string') THEN fieldvalue
                    ELSE CAST (listid AS VARCHAR(300))
                END))) AS txml) PLACING '' FROM 1 FOR 1)) AS userids
        FROM t$cteuserdefinedfields;
    INSERT INTO t$ctemoduleidsforuserdefinedfields
    SELECT DISTINCT
        module_id, fieldid, userids, fieldvalue
        FROM t$cteuserdefinedfieldswithuserids
        CROSS JOIN (SELECT
            module_id, value
            FROM string_split(userids, ',')
            INNER JOIN public.module_audiences
                ON value = user_id) AS a;
    INSERT INTO t$ctemodulecountsforuserdefinedfields
    SELECT
        t$ctemoduleidsforuserdefinedfields.module_id, fieldid, fieldvalue, (SELECT
            COUNT(DISTINCT user_id)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            WHERE modules.module_id = outermodules.module_id AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND user_id IN (SELECT
                value
                FROM string_split(userids, ','))) AS usercount, (CASE
            WHEN outermodules.module_type = 1 THEN CAST ((SELECT
                COUNT(DISTINCT module_audiences.user_id)
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                INNER JOIN public.module_activities_mapping
                    ON module_audiences.module_id = module_activities_mapping.module_id
                INNER JOIN public.learner_activity_analytics
                    ON module_activities_mapping.activity_id = learner_activity_analytics.activity_id AND module_audiences.user_id = learner_activity_analytics.user_id
                WHERE modules.module_id = outermodules.module_id AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_type = 1 AND module_audiences.user_id IN (SELECT
                    value
                    FROM string_split(userids, ','))) AS NUMERIC(5, 2))
            WHEN outermodules.module_type = 2 OR outermodules.module_type = 3 THEN CAST ((SELECT
                COUNT(DISTINCT user_id)
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                WHERE modules.module_id = outermodules.module_id AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_type IN (2, 3) AND module_audiences.completion_percentage > 0 AND user_id IN (SELECT
                    value
                    FROM string_split(userids, ','))) AS NUMERIC(5, 2))
            WHEN outermodules.module_type = 4 THEN CAST ((SELECT
                COUNT(DISTINCT user_id)
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                WHERE modules.module_id = outermodules.module_id AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_type = 4 AND module_audiences.is_complete = 1 AND user_id IN (SELECT
                    value
                    FROM string_split(userids, ','))) AS NUMERIC(5, 2))
        END) AS participationcount, CAST ((SELECT
            COUNT(DISTINCT user_id)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            WHERE modules.module_id = outermodules.module_id AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND is_complete = 1 AND user_id IN (SELECT
                value
                FROM string_split(userids, ','))) AS NUMERIC(5, 2)) AS completioncount
        FROM t$ctemoduleidsforuserdefinedfields
        INNER JOIN public.modules AS outermodules
            ON t$ctemoduleidsforuserdefinedfields.module_id = outermodules.module_id
        WHERE (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1));
    INSERT INTO t$ctemoduleengagementdetails
    SELECT
        t$ctemodulecountsforuserdefinedfields.module_id, fieldid, fieldvalue, usercount, participationcount / COALESCE(usercount, 1) * 100 AS participationpercentage, completioncount / COALESCE(usercount, 1) * 100 AS completionpercentage
        FROM t$ctemodulecountsforuserdefinedfields;
    INSERT INTO t$cteactivityidsforuserdefinedfields
    SELECT DISTINCT
        activities.activity_id, fieldid, userids, fieldvalue
        FROM t$ctemoduleidsforuserdefinedfields
        INNER JOIN public.modules
            ON t$ctemoduleidsforuserdefinedfields.module_id = modules.module_id
        INNER JOIN public.module_activities_mapping
            ON t$ctemoduleidsforuserdefinedfields.module_id = module_activities_mapping.module_id
        INNER JOIN public.activities
            ON module_activities_mapping.activity_id = activities.activity_id
        WHERE ((activity_type_id = 2 AND public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) OR activity_type_id IN (3) OR (activity_type_id = 6 AND LOWER(activity_meta_information) LIKE LOWER('%thetrainingarcade.com%'))) AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1));
    INSERT INTO t$cteassesmentengagementdetails
    SELECT
        activity_id, fieldid, fieldvalue, (SELECT
            COUNT(DISTINCT learner_activity_analytics.user_id)
            FROM public.learner_activity_analytics
            WHERE activity_id = outeractivities.activity_id AND user_id IN (SELECT
                value
                FROM string_split(userids, ','))) AS usercount, (CAST ((SELECT
            COUNT(userid)
            FROM public.activityscores_view
            WHERE activityid = outeractivities.activity_id AND LOWER(result) = LOWER('Pass') AND userid IN (SELECT
                value
                FROM string_split(userids, ','))) AS NUMERIC(5, 2)) / COALESCE((NULLIF((SELECT
            COUNT(DISTINCT learner_activity_analytics.user_id)
            FROM public.learner_activity_analytics
            WHERE activity_id = outeractivities.activity_id AND user_id IN (SELECT
                value
                FROM string_split(userids, ','))), 0)), 1) * 100) AS passpercentage, (SELECT
            AVG(userscorepercentage)
            FROM public.activityscores_view
            WHERE activityid = outeractivities.activity_id AND userid IN (SELECT
                user_id
                FROM t$cteusermanager)) AS averagescore
        FROM t$cteactivityidsforuserdefinedfields AS outeractivities;
    return query
    SELECT
        fieldname, fieldvalue, listid, (SELECT
            COUNT(DISTINCT item)
            FROM public.util_splitstring(userids, ',')) AS usercount, (SELECT
            COUNT(DISTINCT skill_id)
            FROM public.skill_users_mapping
            WHERE user_id IN (SELECT
                value
                FROM string_split(userids, ',')) AND EXISTS (SELECT
                module_id
                FROM public.modules
                WHERE modules.skill_id = skill_users_mapping.skill_id AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)))) AS skillcount, (SELECT
            COUNT(DISTINCT modules.module_id)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND user_id IN (SELECT
                value
                FROM string_split(userids, ','))) AS modulecount, (SELECT
            COUNT(DISTINCT journey_users.journey_id)
            FROM public.journey_users
            INNER JOIN public.learner_journeys
                ON journey_users.journey_id = learner_journeys.journey_id
            WHERE learner_journeys.journey_type = 1 AND user_id IN (SELECT
                value
                FROM string_split(userids, ','))) AS journeycount, COALESCE((SELECT
            CAST (SUM(usercount * participationpercentage) / COALESCE(NULLIF(SUM(usercount), 0), 1) AS NUMERIC(5, 2))
            FROM t$ctemoduleengagementdetails
            WHERE t$ctemoduleengagementdetails.fieldid = t$cteuserdefinedfieldswithuserids.fieldid AND LOWER(t$ctemoduleengagementdetails.fieldvalue) = LOWER(t$cteuserdefinedfieldswithuserids.fieldvalue)), 0) AS participationpercentage, COALESCE((SELECT
            CAST (SUM(usercount * completionpercentage) / COALESCE(NULLIF(SUM(usercount), 0), 1) AS NUMERIC(5, 2))
            FROM t$ctemoduleengagementdetails
            WHERE t$ctemoduleengagementdetails.fieldid = t$cteuserdefinedfieldswithuserids.fieldid AND LOWER(t$ctemoduleengagementdetails.fieldvalue) = LOWER(t$cteuserdefinedfieldswithuserids.fieldvalue)), 0) AS completionpercentage, (SELECT
            COUNT(DISTINCT activities.activity_id)
            FROM public.activities
            INNER JOIN public.module_activities_mapping
                ON activities.activity_id = module_activities_mapping.activity_id
            INNER JOIN public.module_audiences
                ON module_activities_mapping.module_id = module_audiences.module_id
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND ((activity_type_id = 2 AND public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) OR activity_type_id IN (3) OR (activity_type_id = 6 AND LOWER(activity_meta_information) LIKE LOWER('%thetrainingarcade.com%'))) AND user_id IN (SELECT
                value
                FROM string_split(userids, ','))) AS assesmentcount, COALESCE((SELECT
            COUNT(user_id)
            FROM (SELECT DISTINCT
                module_audiences.user_id
                FROM public.activities
                INNER JOIN public.module_activities_mapping
                    ON activities.activity_id = module_activities_mapping.activity_id
                INNER JOIN public.learner_activity_analytics
                    ON activities.activity_id = learner_activity_analytics.activity_id
                INNER JOIN public.module_audiences
                    ON module_activities_mapping.module_id = module_audiences.module_id AND learner_activity_analytics.user_id = module_audiences.user_id
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND ((activity_type_id = 2 AND public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) OR activity_type_id IN (3)) AND module_audiences.user_id IN (SELECT
                    value
                    FROM string_split(userids, ','))
            UNION
            SELECT DISTINCT
                module_audiences.user_id
                FROM public.activities
                INNER JOIN public.module_activities_mapping
                    ON activities.activity_id = module_activities_mapping.activity_id
                INNER JOIN public.learner_activity_analytics
                    ON activities.activity_id = learner_activity_analytics.activity_id
                INNER JOIN public.module_audiences
                    ON module_activities_mapping.module_id = module_audiences.module_id AND learner_activity_analytics.user_id = module_audiences.user_id
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND (activity_type_id = 6 AND LOWER(activity_meta_information) LIKE LOWER('%thetrainingarcade.com%')) AND module_audiences.user_id IN (SELECT
                    value
                    FROM string_split(userids, ','))) AS a), 0) AS assesmentusercount, COALESCE((SELECT
            CAST (SUM(usercount * passpercentage) / COALESCE(NULLIF(SUM(usercount), 0), 1) AS NUMERIC(5, 2))
            FROM t$cteassesmentengagementdetails
            WHERE t$cteassesmentengagementdetails.fieldid = t$cteuserdefinedfieldswithuserids.fieldid AND LOWER(t$cteassesmentengagementdetails.fieldvalue) = LOWER(t$cteuserdefinedfieldswithuserids.fieldvalue)), 0) AS passpercentage, COALESCE((SELECT
            CAST (SUM(usercount * averagescore) / COALESCE(NULLIF(SUM(usercount), 0), 1) AS NUMERIC(5, 2))
            FROM t$cteassesmentengagementdetails
            WHERE t$cteassesmentengagementdetails.fieldid = t$cteuserdefinedfieldswithuserids.fieldid AND LOWER(t$cteassesmentengagementdetails.fieldvalue) = LOWER(t$cteuserdefinedfieldswithuserids.fieldvalue)), 0) AS averagescore
        FROM t$cteuserdefinedfieldswithuserids
        ORDER BY fieldvalue NULLS FIRST;
    /*
    
    DROP TABLE IF EXISTS t$cteusermanager;
    */
    /*
    
    Temporary table must be removed before end of the function.
    */
    /*
    
    DROP TABLE IF EXISTS t$cteusermetadatausers;
    */
    /*
    
    Temporary table must be removed before end of the function.
    */
    /*
    
    DROP TABLE IF EXISTS t$cteuserdefinedfields;
    */
    /*
    
    Temporary table must be removed before end of the function.
    */
    /*
    
    DROP TABLE IF EXISTS t$cteuserdefinedfieldswithuserids;
    */
    /*
    
    Temporary table must be removed before end of the function.
    */
    /*
    
    DROP TABLE IF EXISTS t$ctemoduleidsforuserdefinedfields;
    */
    /*
    
    Temporary table must be removed before end of the function.
    */
    /*
    
    DROP TABLE IF EXISTS t$ctemodulecountsforuserdefinedfields;
    */
    /*
    
    Temporary table must be removed before end of the function.
    */
    /*
    
    DROP TABLE IF EXISTS t$ctemoduleengagementdetails;
    */
    /*
    
    Temporary table must be removed before end of the function.
    */
    /*
    
    DROP TABLE IF EXISTS t$cteassesmentengagementdetails;
    */
    /*
    
    Temporary table must be removed before end of the function.
    */
    /*
    
    DROP TABLE IF EXISTS t$cteactivityidsforuserdefinedfields;
    */
    /*
    
    Temporary table must be removed before end of the function.
    */
END;
$function$
;