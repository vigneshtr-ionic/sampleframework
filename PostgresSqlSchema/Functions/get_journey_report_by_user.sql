CREATE OR REPLACE FUNCTION public.get_journey_report_by_user(par_journeyid integer, par_takecount integer DEFAULT 0, par_skipcount integer DEFAULT 0, par_totalusercount integer DEFAULT NULL::integer)
 RETURNS TABLE(userid integer, username character varying, userfullname character varying, journeymodulecount character varying, skillcount integer, modulecount integer, participationcount numeric, completioncount integer, assesmentcount integer, assesmentusercount integer, passcount integer, averagescore numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
   
    CREATE TEMPORARY TABLE t$tbluserdetail
    (user_id INTEGER);
    CREATE TEMPORARY TABLE t$tbljourneymoduleids
    (module_id INTEGER);
    CREATE TEMPORARY TABLE t$tblactivityscoresview
    (activityid INTEGER,
        userid INTEGER,
        userscorepercentage NUMERIC(18, 0),
        result VARCHAR(20));
    CREATE TEMPORARY TABLE t$tbltempresults
    (userid INTEGER,
        journeymodulecount INTEGER,
        skillcount INTEGER,
        modulecount INTEGER,
        participationcount INTEGER,
        completioncount INTEGER,
        assesmentcount INTEGER,
        assesmentusercount INTEGER,
        passcount INTEGER,
        averagescore INTEGER);

    IF par_takeCount > 0 THEN
        INSERT INTO t$tbluserdetail
        SELECT
            users.user_id
            FROM public.journey_users
            JOIN public.users
                ON journey_users.user_id = users.user_id
            WHERE journey_id = par_journeyId
            ORDER BY users.user_id NULLS FIRST
            OFFSET (par_skipCount) LIMIT (par_takeCount);
    ELSE
        INSERT INTO t$tbluserdetail
        SELECT
            users.user_id
            FROM public.journey_users
            JOIN public.users
                ON journey_users.user_id = users.user_id
            WHERE journey_id = par_journeyId
            ORDER BY users.user_id NULLS FIRST;
    END IF;
    INSERT INTO t$tbljourneymoduleids
    SELECT DISTINCT
        module_id
        FROM public.journey_modules AS jm
        WHERE jm.journey_id = par_journeyId AND order_no != 0 AND order_no IS NOT NULL;
    par_totalUserCount := (SELECT
        COUNT(user_id)
        FROM public.journey_users
        WHERE journey_id = par_journeyId);
    INSERT INTO t$tblactivityscoresview
    SELECT
        *
        FROM public.activityscores_view
        WHERE userid IN (SELECT
            user_id
            FROM t$tbluserdetail);
    INSERT INTO t$tbltempresults
    SELECT
        t$tbluserdetail.user_id AS userid, (SELECT
            COUNT(*)
            FROM t$tbljourneymoduleids) AS journeymodulecount, (SELECT
            COUNT(DISTINCT skill_id)
            FROM public.skill_users_mapping
            WHERE user_id = user_id AND EXISTS (SELECT
                m.module_id
                FROM public.modules AS m
                WHERE m.module_id IN (SELECT
                    *
                    FROM t$tbljourneymoduleids) AND m.skill_id = skill_users_mapping.skill_id AND (m.module_state IN (2, 4) OR (m.module_type = 4 AND m.module_state IN (2, 3)) OR (m.module_type = 2 AND m.module_state = 1)))) AS skillcount, (SELECT
            COUNT(DISTINCT module_audiences.module_id)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            WHERE module_audiences.module_id IN (SELECT
                *
                FROM t$tbljourneymoduleids) AND user_id = t$tbluserdetail.user_id AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1))) AS modulecount, (SELECT
            COUNT(module_id)
            FROM (SELECT DISTINCT
                module_audiences.module_id
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                INNER JOIN public.module_activities_mapping
                    ON module_audiences.module_id = module_activities_mapping.module_id
                INNER JOIN public.learner_activity_analytics
                    ON module_activities_mapping.activity_id = learner_activity_analytics.activity_id AND module_audiences.user_id = learner_activity_analytics.user_id
                WHERE module_audiences.module_id IN (SELECT
                    *
                    FROM t$tbljourneymoduleids) AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_type = 1 AND module_audiences.user_id = t$tbluserdetail.user_id
            UNION
            SELECT DISTINCT
                module_audiences.module_id
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                WHERE module_audiences.module_id IN (SELECT
                    *
                    FROM t$tbljourneymoduleids) AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_type IN (2, 3) AND module_audiences.completion_percentage > 0 AND user_id = t$tbluserdetail.user_id
            UNION
            SELECT DISTINCT
                module_audiences.module_id
                FROM public.module_audiences
                INNER JOIN public.modules
                    ON module_audiences.module_id = modules.module_id
                WHERE module_audiences.module_id IN (SELECT
                    *
                    FROM t$tbljourneymoduleids) AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND modules.module_type = 4 AND module_audiences.is_complete = 1 AND user_id = t$tbluserdetail.user_id) AS a) AS participationcount, (SELECT
            COUNT(DISTINCT module_audiences.module_id)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id AND is_complete = 1
            WHERE module_audiences.module_id IN (SELECT
                *
                FROM t$tbljourneymoduleids) AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND user_id = t$tbluserdetail.user_id) AS completioncount, (SELECT
            COUNT(DISTINCT activities.activity_id)
            FROM public.activities
            INNER JOIN public.module_activities_mapping
                ON activities.activity_id = module_activities_mapping.activity_id
            INNER JOIN public.module_audiences
                ON module_activities_mapping.module_id = module_audiences.module_id
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id AND module_audiences.user_id = t$tbluserdetail.user_id
            WHERE user_id = t$tbluserdetail.user_id AND module_audiences.module_id IN (SELECT
                *
                FROM t$tbljourneymoduleids) AND ((activity_type_id = 2 AND public.is_grading_allowed_on_assignment_activity(module_activities_mapping.activity_id) = 1) OR activity_type_id IN (3) OR (activity_type_id = 6 AND LOWER(activity_meta_information) LIKE LOWER('%thetrainingarcade.com%')))) AS assesmentcount, 1 AS assesmentusercount, COALESCE((SELECT
            COUNT(DISTINCT module_activities_mapping.activity_id)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            INNER JOIN public.module_activities_mapping
                ON module_audiences.module_id = module_activities_mapping.module_id
            INNER JOIN t$tblactivityscoresview
                ON module_activities_mapping.activity_id = t$tblactivityscoresview.activityid AND module_audiences.user_id = t$tblactivityscoresview.userid
            WHERE module_audiences.module_id IN (SELECT
                *
                FROM t$tbljourneymoduleids) AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND LOWER(t$tblactivityscoresview.result) = LOWER('Pass') AND module_audiences.user_id = t$tbluserdetail.user_id), 0) AS passcount, COALESCE((SELECT
            AVG(userscorepercentage)
            FROM public.module_audiences
            INNER JOIN public.modules
                ON module_audiences.module_id = modules.module_id
            INNER JOIN public.module_activities_mapping
                ON module_audiences.module_id = module_activities_mapping.module_id
            INNER JOIN t$tblactivityscoresview
                ON module_activities_mapping.activity_id = t$tblactivityscoresview.activityid AND module_audiences.user_id = t$tblactivityscoresview.userid
            WHERE module_audiences.module_id IN (SELECT
                *
                FROM t$tbljourneymoduleids) AND (modules.module_state IN (2, 4) OR (modules.module_type = 4 AND modules.module_state IN (2, 3)) OR (modules.module_type = 2 AND modules.module_state = 1)) AND module_audiences.user_id = t$tbluserdetail.user_id), 0) AS averagescore
        FROM t$tbluserdetail
        ORDER BY t$tbluserdetail.user_id NULLS FIRST;
return query
    SELECT
        userid, users.user_name AS username, users.display_name AS userfullname, journeymodulecount, skillcount, modulecount,
        CASE
            WHEN modulecount > 0 THEN CAST (((CAST (participationcount AS DOUBLE PRECISION) / CAST (modulecount AS DOUBLE PRECISION)) * 100) AS NUMERIC(18, 2))
            ELSE 0
        END AS participationcount,
        CASE
            WHEN modulecount > 0 THEN CAST (((CAST (completioncount AS DOUBLE PRECISION) / CAST (modulecount AS DOUBLE PRECISION)) * 100) AS NUMERIC(18, 2))
            ELSE 0
        END AS completioncount, assesmentcount, assesmentusercount,
        CASE
            WHEN assesmentcount > 0 THEN CAST ((CAST (passcount AS DOUBLE PRECISION) / CAST (assesmentcount AS DOUBLE PRECISION)) * 100 AS NUMERIC(18, 2))
            ELSE 0
        END AS passcount, averagescore
        FROM t$tbltempresults
        INNER JOIN public.users
            ON users.user_id = t$tbltempresults.userid;
   
    
    DROP TABLE IF EXISTS t$tbluserdetail;
   
    
    DROP TABLE IF EXISTS t$tbljourneymoduleids;
   
    
    DROP TABLE IF EXISTS t$tblactivityscoresview;
  
    
    DROP TABLE IF EXISTS t$tbltempresults;
   
END;
$function$
;