CREATE OR REPLACE FUNCTION public.get_organisation_report_by_modules(par_managerid integer, par_managertypeid integer, par_reporteetype integer, par_skillid integer, par_iscomplete integer DEFAULT NULL::integer, par_isparticipation integer DEFAULT NULL::integer, par_startdate timestamp without time zone DEFAULT NULL::timestamp without time zone, par_enddate timestamp without time zone DEFAULT NULL::timestamp without time zone)
 RETURNS TABLE(moduleid integer, modulename text, moduleimage text, moduletype integer, skillid integer, skillname text, usercount integer, participationcount integer, completioncount integer, assesmentcount integer, assesmentusercount integer, passpercentage numeric, averagescore numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
  
    CREATE TEMPORARY TABLE t$cteusermanager
    (user_id INTEGER);
    CREATE TEMPORARY TABLE t$cteassesmentengagementdetails
    (activity_id INTEGER,
        module_id INTEGER,
        usercount INTEGER,
        passpercentage NUMERIC(5, 2),
        averagescore NUMERIC(5, 2));
    CREATE TEMPORARY TABLE t$ctemoduleaudiences
    (module_id INTEGER,
        user_id INTEGER,
        completion_percentage DOUBLE PRECISION,
        is_complete NUMERIC(1, 0));
    CREATE TEMPORARY TABLE t$ctemodulehasassesmentsformanager
    (module_id INTEGER,
        hasassesments INTEGER);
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
        module_id, module_audiences.user_id, completion_percentage, is_complete
        FROM public.module_audiences
        INNER JOIN t$cteusermanager
            ON module_audiences.user_id = t$cteusermanager.user_id
        WHERE (par_startDate IS NULL OR completed_on >= par_startDate) AND (par_endDate IS NULL OR completed_on <= par_endDate);
    INSERT INTO t$ctemodulehasassesmentsformanager
    SELECT
        module_id,
        CASE
            WHEN public.hasassesmentsformanager(par_managerId, par_managerTypeId, par_reporteeType, NULL::INTEGER, module_id::INTEGER) = 1 THEN 1
            ELSE 0
        END AS hasassesments
        FROM (SELECT DISTINCT
            module_id
            FROM t$ctemoduleaudiences) AS a;
    INSERT INTO t$cteassesmentengagementdetails
    SELECT
        activity_id, (SELECT
            module_id
            FROM public.module_activities_mapping
            WHERE activity_id = outeractivities.activity_id
            LIMIT 1) AS module_id, (SELECT
            COUNT(DISTINCT learner_activity_analytics.user_id)
            FROM public.learner_activity_analytics
            WHERE activity_id = outeractivities.activity_id AND user_id IN (SELECT
                user_id
                FROM t$cteusermanager)) AS usercount, (CAST ((SELECT
            COUNT(userid)
            FROM public.activityscores_view
            WHERE activityid = outeractivities.activity_id AND LOWER(result) = LOWER('Pass') AND userid IN (SELECT
                user_id
                FROM t$cteusermanager)) AS NUMERIC(5, 2)) / COALESCE((NULLIF((SELECT
            COUNT(DISTINCT learner_activity_analytics.user_id)
            FROM public.learner_activity_analytics
            WHERE activity_id = outeractivities.activity_id AND user_id IN (SELECT
                user_id
                FROM t$cteusermanager)), 0)), 1) * 100) AS passpercentage, (SELECT
            AVG(userscorepercentage)
            FROM public.activityscores_view
            WHERE activityid = outeractivities.activity_id AND userid IN (SELECT
                user_id
                FROM t$cteusermanager)) AS averagescore
        FROM public.activities AS outeractivities
        WHERE activity_id IN (SELECT
            activityid
            FROM t$ctemoduleaudiences
            INNER JOIN public.modules
                ON t$ctemoduleaudiences.module_id = modules.module_id
            INNER JOIN public.module_activities_mapping
                ON t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
            INNER JOIN public.activityscores_view
                ON module_activities_mapping.activity_id = activityscores_view.activityid AND t$ctemoduleaudiences.user_id = activityscores_view.userid
            WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND t$ctemoduleaudiences.user_id IN (SELECT
                user_id
                FROM t$cteusermanager));
    return query
    SELECT
        m.module_id AS moduleid, m.module_name AS modulename, m.module_image_url AS moduleimage, module_type AS moduletype, skills.skill_id AS skillid, skill_name AS skillname, (SELECT
            COUNT(DISTINCT user_id)
            FROM t$ctemoduleaudiences
            INNER JOIN public.modules
                ON t$ctemoduleaudiences.module_id = modules.module_id
            WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND t$ctemoduleaudiences.module_id = m.module_id) AS usercount, (SELECT
            COUNT(user_id)
            FROM (SELECT DISTINCT
                t$ctemoduleaudiences.user_id
                FROM t$ctemoduleaudiences
                INNER JOIN public.modules
                    ON t$ctemoduleaudiences.module_id = modules.module_id
                INNER JOIN public.module_activities_mapping
                    ON t$ctemoduleaudiences.module_id = module_activities_mapping.module_id
                INNER JOIN public.learner_activity_analytics
                    ON module_activities_mapping.activity_id = learner_activity_analytics.activity_id AND t$ctemoduleaudiences.user_id = learner_activity_analytics.user_id
                WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_id = m.module_id AND modules.module_type = 1
            UNION
            SELECT DISTINCT
                user_id
                FROM t$ctemoduleaudiences
                INNER JOIN public.modules
                    ON t$ctemoduleaudiences.module_id = modules.module_id
                WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_type IN (2, 3) AND modules.module_id = m.module_id AND t$ctemoduleaudiences.completion_percentage > 0
            UNION
            SELECT DISTINCT
                user_id
                FROM t$ctemoduleaudiences
                INNER JOIN public.modules
                    ON t$ctemoduleaudiences.module_id = modules.module_id
                WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_type = 4 AND modules.module_id = m.module_id AND t$ctemoduleaudiences.is_complete = 1) AS a) AS participationcount, (SELECT
            COUNT(DISTINCT user_id)
            FROM t$ctemoduleaudiences
            INNER JOIN public.modules
                ON t$ctemoduleaudiences.module_id = modules.module_id AND is_complete = 1
            WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_id = m.module_id) AS completioncount,
        CASE
            WHEN hasassesments = 1 THEN (SELECT
                COUNT(DISTINCT activities.activity_id)
                FROM public.activities
                INNER JOIN public.module_activities_mapping
                    ON activities.activity_id = module_activities_mapping.activity_id
                INNER JOIN t$ctemoduleaudiences
                    ON module_activities_mapping.module_id = t$ctemoduleaudiences.module_id
                INNER JOIN public.modules
                    ON t$ctemoduleaudiences.module_id = modules.module_id
                WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_id = m.module_id AND ((activity_type_id = 2 AND public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) OR activity_type_id IN (3) OR (activity_type_id = 6 AND LOWER(activity_meta_information) LIKE LOWER('%thetrainingarcade.com%'))))
            ELSE 0
        END AS assesmentcount,
        CASE
            WHEN hasassesments = 1 THEN COALESCE((SELECT
                COUNT(user_id)
                FROM (SELECT DISTINCT
                    t$ctemoduleaudiences.user_id
                    FROM public.activities
                    INNER JOIN public.module_activities_mapping
                        ON activities.activity_id = module_activities_mapping.activity_id
                    INNER JOIN public.learner_activity_analytics
                        ON activities.activity_id = learner_activity_analytics.activity_id
                    INNER JOIN t$ctemoduleaudiences
                        ON module_activities_mapping.module_id = t$ctemoduleaudiences.module_id AND learner_activity_analytics.user_id = t$ctemoduleaudiences.user_id
                    INNER JOIN public.modules
                        ON t$ctemoduleaudiences.module_id = modules.module_id
                    WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_id = m.module_id AND ((activity_type_id = 2 AND public.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) OR activity_type_id IN (3))
                UNION
                SELECT DISTINCT
                    t$ctemoduleaudiences.user_id
                    FROM public.activities
                    INNER JOIN public.module_activities_mapping
                        ON activities.activity_id = module_activities_mapping.activity_id
                    INNER JOIN public.learner_activity_analytics
                        ON activities.activity_id = learner_activity_analytics.activity_id
                    INNER JOIN t$ctemoduleaudiences
                        ON module_activities_mapping.module_id = t$ctemoduleaudiences.module_id AND learner_activity_analytics.user_id = t$ctemoduleaudiences.user_id
                    INNER JOIN public.modules
                        ON t$ctemoduleaudiences.module_id = modules.module_id
                    WHERE (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_id = m.module_id AND (activity_type_id = 6 AND LOWER(activity_meta_information) LIKE LOWER('%thetrainingarcade.com%'))) AS a), 0)
            ELSE 0
        END AS assesmentusercount,
        CASE
            WHEN hasassesments = 1 THEN COALESCE((SELECT
                CAST (SUM(usercount * passpercentage) / COALESCE(NULLIF(SUM(usercount), 0), 1) AS NUMERIC(5, 2))
                FROM t$cteassesmentengagementdetails
                WHERE module_id = m.module_id), 0)
            ELSE 0
        END AS passpercentage,
        CASE
            WHEN hasassesments = 1 THEN COALESCE((SELECT
                CAST (SUM(usercount * averagescore) / COALESCE(NULLIF(SUM(usercount), 0), 1) AS NUMERIC(5, 2))
                FROM t$cteassesmentengagementdetails
                WHERE module_id = m.module_id), 0)
            ELSE 0
        END AS averagescore
        FROM public.modules AS m
        INNER JOIN public.skills
            ON m.skill_id = skills.skill_id
        INNER JOIN t$ctemodulehasassesmentsformanager
            ON m.module_id = t$ctemodulehasassesmentsformanager.module_id
        WHERE m.skill_id = COALESCE(par_skillId, m.skill_id) AND (m.module_state IN (2, 4) OR (m.module_type = 4 AND m.module_state IN (2, 3)) OR (m.module_type = 2 AND m.module_state = 1)) AND ((par_isParticipation IS NULL) OR (par_isParticipation = 1 AND module_type = 1 AND EXISTS (SELECT
            activity_id
            FROM public.learner_activity_analytics
            WHERE activity_id IN (SELECT
                activity_id
                FROM public.module_activities_mapping
                WHERE module_id = m.module_id) AND user_id IN (SELECT
                user_id
                FROM t$ctemoduleaudiences))) OR (par_isParticipation = 1 AND module_type IN (2, 3, 4) AND EXISTS (SELECT
            module_id
            FROM t$ctemoduleaudiences
            WHERE module_id = m.module_id AND completion_percentage > 0))) AND ((par_isComplete IS NULL) OR (par_isComplete = 1 AND EXISTS (SELECT
            module_id
            FROM t$ctemoduleaudiences
            WHERE module_id = m.module_id AND is_complete = 1)))
        ORDER BY m.module_name NULLS FIRST;

    
    DROP TABLE IF EXISTS t$cteusermanager;
   
    
    DROP TABLE IF EXISTS t$cteassesmentengagementdetails;
   
    
    DROP TABLE IF EXISTS t$ctemoduleaudiences;
   
    
    DROP TABLE IF EXISTS t$ctemodulehasassesmentsformanager;
   
END;
$function$
;