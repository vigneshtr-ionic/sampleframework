CREATE OR REPLACE FUNCTION public.get_organisation_report_aggregate_counts(par_managerid integer, par_managertypeid integer, par_reporteetype integer)
 RETURNS TABLE(skillcount integer, modulecount integer, journeycount integer, moduleuserscount integer, moduleparticipationpercentage numeric, modulecompletionpercentage numeric, assesmentcount integer, assesmentusercount integer, assesmentpasspercentage numeric, assesmentaveragescore numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
  
    CREATE TEMPORARY TABLE t$cteusermanager
    (user_id INTEGER);
    CREATE TEMPORARY TABLE t$ctemoduleengagementdetails
    (module_id INTEGER,
        usercount INTEGER,
        participationpercentage NUMERIC(5, 2),
        completionpercentage NUMERIC(5, 2));
    CREATE TEMPORARY TABLE t$cteassesmentengagementdetails
    (activity_id INTEGER,
        usercount INTEGER,
        passpercentage NUMERIC(5, 2),
        averagescore NUMERIC(5, 2));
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
    INSERT INTO t$ctemoduleengagementdetails
    SELECT
        module_id, (SELECT
            COUNT(DISTINCT user_id)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            WHERE modules.module_id = outermodules.module_id AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND user_id IN (SELECT
                user_id
                FROM t$cteusermanager)) AS usercount, (CASE
            WHEN outermodules.module_type = 1 THEN CAST ((SELECT
                COUNT(DISTINCT module_audiences.user_id)
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                INNER JOIN public.module_activities_mapping
                    ON module_audiences.module_id = module_activities_mapping.module_id
                INNER JOIN public.learner_activity_analytics
                    ON module_activities_mapping.activity_id = learner_activity_analytics.activity_id AND module_audiences.user_id = learner_activity_analytics.user_id
                WHERE modules.module_id = outermodules.module_id AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND modules.module_type = 1 AND module_audiences.user_id IN (SELECT
                    user_id
                    FROM t$cteusermanager)) AS NUMERIC(5, 2)) / COALESCE((NULLIF((SELECT
                COUNT(DISTINCT user_id)
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                WHERE modules.module_id = outermodules.module_id AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND user_id IN (SELECT
                    user_id
                    FROM t$cteusermanager)), 0)), 1) * 100
            WHEN outermodules.module_type = 2 OR outermodules.module_type = 3 THEN CAST ((SELECT
                COUNT(DISTINCT user_id)
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                WHERE modules.module_id = outermodules.module_id AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND modules.module_type IN (2, 3) AND module_audiences.completion_percentage > 0 AND user_id IN (SELECT
                    user_id
                    FROM t$cteusermanager)) AS NUMERIC(5, 2)) / COALESCE((NULLIF((SELECT
                COUNT(DISTINCT user_id)
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                WHERE modules.module_id = outermodules.module_id AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND user_id IN (SELECT
                    user_id
                    FROM t$cteusermanager)), 0)), 1) * 100
            WHEN outermodules.module_type = 4 THEN CAST ((SELECT
                COUNT(DISTINCT user_id)
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                WHERE modules.module_id = outermodules.module_id AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND modules.module_type = 4 AND module_audiences.is_complete = 1 AND user_id IN (SELECT
                    user_id
                    FROM t$cteusermanager)) AS NUMERIC(5, 2)) / COALESCE((NULLIF((SELECT
                COUNT(DISTINCT user_id)
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                WHERE modules.module_id = outermodules.module_id AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND user_id IN (SELECT
                    user_id
                    FROM t$cteusermanager)), 0)), 1) * 100
        END) AS participationpercentage, (CAST ((SELECT
            COUNT(DISTINCT user_id)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            WHERE modules.module_id = outermodules.module_id AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND is_complete = 1 AND user_id IN (SELECT
                user_id
                FROM t$cteusermanager)) AS NUMERIC(5, 2)) / COALESCE((NULLIF((SELECT
            COUNT(DISTINCT user_id)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            WHERE modules.module_id = outermodules.module_id AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND user_id IN (SELECT
                user_id
                FROM t$cteusermanager)), 0)), 1) * 100) AS completionpercentage
        FROM public.modules AS outermodules
        WHERE module_id IN (SELECT
            module_id
            FROM public.module_audiences
            WHERE user_id IN (SELECT
                user_id
                FROM t$cteusermanager)) AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1));
    INSERT INTO t$cteassesmentengagementdetails
    SELECT
        activity_id, (SELECT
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
            activity_id
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            INNER JOIN public.module_activities_mapping
                ON module_audiences.module_id = module_activities_mapping.module_id
            WHERE (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND module_audiences.user_id IN (SELECT
                user_id
                FROM t$cteusermanager)) AND ((activity_type_id = 2 AND public.is_grading_allowed_on_assignment_activity(outeractivities.activity_id) = 1) OR activity_type_id IN (3) OR (activity_type_id = 6 AND LOWER(activity_meta_information) LIKE LOWER('%thetrainingarcade.com%')));
    return query 
    SELECT
        (SELECT
            COUNT(DISTINCT skill_id)
            FROM public.skill_users_mapping
            WHERE user_id IN (SELECT
                user_id
                FROM t$cteusermanager) AND EXISTS (SELECT
                module_id
                FROM public.modules
                WHERE modules.skill_id = skill_users_mapping.skill_id AND (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)))) AS skillcount, (SELECT
            COUNT(DISTINCT module_audiences.module_id)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            WHERE (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND user_id IN (SELECT
                user_id
                FROM t$cteusermanager)) AS modulecount, (SELECT
            COUNT(DISTINCT journey_users.journey_id)
            FROM public.journey_users
            INNER JOIN public.learner_journeys
                ON journey_users.journey_id = learner_journeys.journey_id
            WHERE learner_journeys.journey_type = 1 AND user_id IN (SELECT
                user_id
                FROM t$cteusermanager)) AS journeycount, (SELECT
            COUNT(DISTINCT user_id)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            WHERE (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND user_id IN (SELECT
                user_id
                FROM t$cteusermanager)) AS moduleuserscount, COALESCE((SELECT
            CAST (SUM(usercount * participationpercentage) / COALESCE(NULLIF(SUM(usercount), 0), 1) AS NUMERIC(5, 2))
            FROM t$ctemoduleengagementdetails), 0) AS moduleparticipationpercentage, COALESCE((SELECT
            CAST (SUM(usercount * completionpercentage) / COALESCE(NULLIF(SUM(usercount), 0), 1) AS NUMERIC(5, 2))
            FROM t$ctemoduleengagementdetails), 0) AS modulecompletionpercentage, (SELECT
            COUNT(DISTINCT activities.activity_id)
            FROM public.activities
            INNER JOIN public.module_activities_mapping
                ON activities.activity_id = module_activities_mapping.activity_id
            INNER JOIN public.module_audiences
                ON module_activities_mapping.module_id = module_audiences.module_id
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            WHERE (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND ((activity_type_id = 2 AND public.is_grading_allowed_on_assignment_activity(module_activities_mapping.activity_id) = 1) OR activity_type_id IN (3) OR (activity_type_id = 6 AND LOWER(activity_meta_information) LIKE LOWER('%thetrainingarcade.com%'))) AND user_id IN (SELECT
                user_id
                FROM t$cteusermanager)) AS assesmentcount, COALESCE((SELECT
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
                WHERE (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND ((activity_type_id = 2 AND public.is_grading_allowed_on_assignment_activity(module_activities_mapping.activity_id) = 1) OR activity_type_id IN (3)) AND module_audiences.user_id IN (SELECT
                    user_id
                    FROM t$cteusermanager)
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
                WHERE (module_state IN (2, 4) OR (module_type = 4 AND module_state IN (2, 3)) OR (module_type = 2 AND module_state = 1)) AND (activity_type_id = 6 AND LOWER(activity_meta_information) LIKE LOWER('%thetrainingarcade.com%')) AND module_audiences.user_id IN (SELECT
                    user_id
                    FROM t$cteusermanager)) AS a), 0) AS assesmentusercount, COALESCE((SELECT
            CAST (SUM(usercount * passpercentage) / COALESCE(NULLIF(SUM(usercount), 0), 1) AS NUMERIC(5, 2))
            FROM t$cteassesmentengagementdetails), 0) AS assesmentpasspercentage, COALESCE((SELECT
            CAST (SUM(usercount * averagescore) / COALESCE(NULLIF(SUM(usercount), 0), 1) AS NUMERIC(5, 2))
            FROM t$cteassesmentengagementdetails), 0) AS assesmentaveragescore;
    
    
    DROP TABLE IF EXISTS t$cteusermanager;
    
    DROP TABLE IF EXISTS t$ctemoduleengagementdetails;
    
    
    DROP TABLE IF EXISTS t$cteassesmentengagementdetails;
    
END;
$function$
;