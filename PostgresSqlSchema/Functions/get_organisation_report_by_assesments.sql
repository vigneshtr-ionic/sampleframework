CREATE OR REPLACE FUNCTION public.get_organisation_report_by_assesments(par_managerid integer, par_managertypeid integer, par_reporteetype integer, par_result character varying DEFAULT NULL::character varying)
 RETURNS TABLE(activityid integer, activityname text, modulename text, skillname text, usercount integer, attemptcount integer, passcount integer, averagescore numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
   
    CREATE TEMPORARY TABLE t$cteusermanager
    (user_id INTEGER);
    CREATE TEMPORARY TABLE t$ctemoduleaudiences
    (module_id INTEGER,
        user_id INTEGER,
        completion_percentage DOUBLE PRECISION,
        is_complete NUMERIC(1, 0));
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
    INSERT INTO t$ctemoduleaudiences
    SELECT
        module_id, user_id, completion_percentage, is_complete
        FROM public.module_audiences
        WHERE user_id IN (SELECT
            user_id
            FROM t$cteusermanager);
    return query
    SELECT
        activities.activity_id AS activityid, activity_name AS activityname, module_name AS modulename, skill_name AS skillname, (SELECT
            COUNT(DISTINCT user_id)
            FROM t$ctemoduleaudiences
            INNER JOIN public.modules
                ON t$ctemoduleaudiences.module_id = modules.module_id
            INNER JOIN public.module_activities_mapping
                ON t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
            WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND t$ctemoduleaudiences.module_id = m.module_id AND module_activities_mapping.activity_id = activities.activity_id) AS usercount, (SELECT
            COUNT(DISTINCT learner_activity_analytics.user_id)
            FROM public.learner_activity_analytics
            INNER JOIN t$ctemoduleaudiences
                ON learner_activity_analytics.user_id = t$ctemoduleaudiences.user_id
            WHERE activity_id = activities.activity_id) AS attemptcount, (SELECT
            COUNT(DISTINCT t$ctemoduleaudiences.user_id)
            FROM t$ctemoduleaudiences
            INNER JOIN public.modules
                ON t$ctemoduleaudiences.module_id = modules.module_id
            INNER JOIN public.module_activities_mapping
                ON t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
            INNER JOIN public.activityscores_view
                ON module_activities_mapping.activity_id = activityscores_view.activityid AND t$ctemoduleaudiences.user_id = activityscores_view.userid
            WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_id = m.module_id AND LOWER(activityscores_view.result) = LOWER('Pass') AND module_activities_mapping.activity_id = activities.activity_id) AS passcount, COALESCE((SELECT
            AVG(userscorepercentage) AS userscorepercentage
            FROM t$ctemoduleaudiences
            INNER JOIN public.modules
                ON t$ctemoduleaudiences.module_id = modules.module_id
            INNER JOIN public.module_activities_mapping
                ON t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
            INNER JOIN public.activityscores_view
                ON module_activities_mapping.activity_id = activityscores_view.activityid AND t$ctemoduleaudiences.user_id = activityscores_view.userid
            WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_id = m.module_id AND module_activities_mapping.activity_id = activities.activity_id AND module_activities_mapping.activity_id = activities.activity_id), 0) AS averagescore
        FROM public.activities
        INNER JOIN public.module_activities_mapping
            ON activities.activity_id = module_activities_mapping.activity_id
        INNER JOIN public.modules AS m
            ON module_activities_mapping.module_id = m.module_id
        INNER JOIN public.skills
            ON m.skill_id = skills.skill_id
        WHERE activities.activity_id IN (SELECT
            activity_id
            FROM t$ctemoduleaudiences
            INNER JOIN public.modules
                ON t$ctemoduleaudiences.module_id = modules.module_id
            INNER JOIN public.module_activities_mapping
                ON t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
            WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND t$ctemoduleaudiences.user_id IN (SELECT
                user_id
                FROM t$cteusermanager) AND ((activity_type_id = 2 AND public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) OR activity_type_id IN (3) OR (activity_type_id = 6 AND LOWER(activity_meta_information) LIKE LOWER('%thetrainingarcade.com%')))) AND ((par_result IS NULL) OR (LOWER(par_result) = LOWER('Pass') AND EXISTS (SELECT
            activityid
            FROM public.activityscores_view
            WHERE activityid = activities.activity_id AND LOWER(result) = LOWER('Pass') AND userid IN (SELECT
                user_id
                FROM t$cteusermanager))))
        ORDER BY activity_name NULLS FIRST;
    
    DROP TABLE IF EXISTS t$cteusermanager;
   
    
    DROP TABLE IF EXISTS t$ctemoduleaudiences;
    
END;
$function$
;