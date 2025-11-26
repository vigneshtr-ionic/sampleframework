CREATE OR REPLACE FUNCTION public.get_journey_analytics_by_completed_learning_hours(par_journeyid integer, par_adminuserid integer DEFAULT NULL::integer, par_includeinactiveusers numeric DEFAULT 0, INOUT p_refcur refcursor DEFAULT NULL::refcursor)
 RETURNS refcursor
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_journeyLaunchedDate TIMESTAMP WITHOUT TIME ZONE;
   
    var_completedLearningHours NUMERIC(18, 2);
    var_moduleCompletedLearningHours NUMERIC(18, 2);
    var_artefactCompletedLearningHours NUMERIC(18, 2);
    var_usersCount INTEGER ;
	
    var_minCompletedLearningHours NUMERIC(18, 2) ;
	
    var_maxCompletedLearningHours NUMERIC(18, 2) ;
	
BEGIN
	SELECT (Journey_MetaData->>'$.publishedOn')::TIMESTAMP into var_journeyLaunchedDate  FROM Learner_Journeys where Journey_Id = par_journeyid;
    CREATE TEMPORARY TABLE t$tblfiltereduserids
    (user_id INTEGER);
    select * from  public.filter_user_ids(NULL, NULL, NULL, NULL, NULL, par_adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, par_journeyId, par_includeInactiveUsers, NULL, NULL);
    INSERT INTO t$tblfiltereduserids
    SELECT
        *
        FROM public.filteruserids(NULL, NULL, NULL, NULL, NULL, par_adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, par_journeyId, par_includeInactiveUsers, NULL, NULL);
		SELECT
        COUNT(1) into var_usersCount
        FROM t$tblfiltereduserids;
    CREATE TEMPORARY TABLE t$tmpjourneyskilldetails
    (skillid INTEGER,
        disprzskillid INTEGER,
        skillname TEXT,
        totalrecommendedlearninghrs NUMERIC(18, 2));
    CREATE TEMPORARY TABLE t$tmpjourneyuserdetails
    (userid INTEGER,
        skillid INTEGER,
        completedlearninghours NUMERIC(18, 2));
    CREATE TEMPORARY TABLE t$tmpusermoduledetails
    (userid INTEGER,
        moduleid INTEGER,
        timespent NUMERIC(18, 2));
    CREATE TEMPORARY TABLE t$tmpuserartefactedetails
    (userid INTEGER,
        timespent NUMERIC(18, 2));
    CREATE TEMPORARY TABLE t$tmpusercompletiondetails
    (userid INTEGER,
        totalcompletedlearninghours NUMERIC(18, 2));
    INSERT INTO t$tmpusermoduledetails
    SELECT
        ju.user_id, m.module_id, CAST (public.getlearninghourscompletedonmodulebylearner(ju.user_id, m.module_id) AS NUMERIC(18, 2)) / 60
        FROM public.journey_users AS ju
        INNER JOIN t$tblfiltereduserids
            ON t$tblfiltereduserids.user_id = ju.user_id
        INNER JOIN public.module_audiences AS ma
            ON ju.user_id = ma.user_id
        INNER JOIN public.modules AS m
            ON ma.module_id = m.module_id
        WHERE ma.published_on > var_journeyLaunchedDate AND m.skill_id IN (SELECT
            skill_id
            FROM public.journey_skills_plan
            WHERE journey_id = par_journeyId) AND ju.journey_id = par_journeyId;
    var_moduleCompletedLearningHours := CAST ((SELECT
        SUM(timespent)
        FROM t$tmpusermoduledetails) / var_usersCount AS NUMERIC(18, 2));

    IF var_moduleCompletedLearningHours IS NULL THEN
        var_moduleCompletedLearningHours := 0;
    END IF;
    INSERT INTO t$tmpuserartefactedetails
    SELECT
    ju.User_Id,
    CAST(ISNULL(aa.Cumulative_Time_Spent,0) as decimal(18,2))/60
    FROM
    Journey_Users ju
    INNER JOIN t$tblfiltereduserids ON t$tblfiltereduserids.User_Id = ju.User_Id
    INNER JOIN Artifact_Audiences aa ON ju.User_Id = aa.User_Id
    INNER JOIN Artifacts a ON aa.Artifact_Id = a.Artifact_Id
    INNER JOIN Journey_Skills_Plan jsp on ju.Journey_Id = jsp.Journey_Id
    INNER JOIN Skills s ON jsp.Skill_Id = s.Skill_ID
    WHERE ju.Journey_Id = par_journeyid
    AND (
    (((Associated_Disprz_Skills IS NULL OR LEN(Associated_Disprz_Skills) = 0) AND Client_Skill_Id = s.Skill_ID))
    OR
    (Associated_Disprz_Skills IS NOT NULL AND LEN(Associated_Disprz_Skills) > 0 AND EXISTS(SELECT Value from json_array_elements(Associated_Disprz_Skills::json) where value = s.Disprz_Skill_Id)))
    AND aa.Enrolled_On > var_journeyLaunchedDate;
    
    var_artefactCompletedLearningHours := CAST (CAST ((SELECT
        SUM(timespent)
        FROM t$tmpuserartefactedetails) AS NUMERIC(18, 2)) / var_usersCount AS NUMERIC(18, 2));

    IF var_artefactCompletedLearningHours IS NULL THEN
        var_artefactCompletedLearningHours := 0;
    END IF;
    /* SET @completedLearningHours = @moduleCompletedLearningHours + @artefactCompletedLearningHours */
    INSERT INTO t$tmpjourneyskilldetails
    SELECT
        s.skill_id, s.disprz_skill_id, s.skill_name, (SELECT
            COALESCE(SUM(target_learning_hours), 0)
            FROM public.journey_skill_enrollments
            INNER JOIN t$tblfiltereduserids
                ON t$tblfiltereduserids.user_id = journey_skill_enrollments.user_id
            WHERE journey_id = par_journeyId AND skill_id = s.skill_id)
        FROM public.journey_skills_plan AS jsp
        INNER JOIN public.skills AS s
            ON jsp.skill_id = s.skill_id
        WHERE jsp.journey_id = par_journeyId;
    INSERT INTO t$tmpjourneyuserdetails
    SELECT 
        journey_skill_enrollments.user_id, skill_id, public.get_learning_hours_completed_on_skill_by_learner(journey_skill_enrollments.user_id, skill_id, var_journeyLaunchedDate, 1, 1) / 60
        FROM public.journey_skill_enrollments
        INNER JOIN t$tblfiltereduserids
            ON t$tblfiltereduserids.user_id = journey_skill_enrollments.user_id
        WHERE journey_id = par_journeyId;
    var_completedLearningHours := CAST (CAST ((SELECT
        SUM(completedlearninghours)
        FROM t$tmpjourneyuserdetails) AS NUMERIC(18, 2)) / var_usersCount AS NUMERIC(18, 2));
    INSERT INTO t$tmpusercompletiondetails
    SELECT
        userid, SUM(completedlearninghours)
        FROM t$tmpjourneyuserdetails
        GROUP BY userid;
		SELECT 
        MIN(totalcompletedlearninghours)  into var_minCompletedLearningHours
        FROM t$tmpusercompletiondetails;
		
		SELECT
        max (totalcompletedlearninghours) into var_maxCompletedLearningHours
        FROM t$tmpusercompletiondetails;
		
    OPEN p_refcur FOR
    SELECT
        skillid, skillname, disprzskillid, CAST (((SELECT
            SUM(completedlearninghours)
            FROM t$tmpjourneyuserdetails
            WHERE t$tmpjourneyuserdetails.skillid = t$tmpjourneyskilldetails.skillid) / var_usersCount) AS NUMERIC(18, 2)) AS avgskillcompletedlearninghours,
        CASE
            WHEN var_completedLearningHours != 0 THEN CAST (((((SELECT
                SUM(completedlearninghours)
                FROM t$tmpjourneyuserdetails
                WHERE t$tmpjourneyuserdetails.skillid = t$tmpjourneyskilldetails.skillid) / var_usersCount) / var_completedLearningHours) * 100) AS NUMERIC(18, 2))
            ELSE 0
        END AS skillcompletedlearninghourspercent, var_completedLearningHours AS avgjourneycompletedlearninghours, var_moduleCompletedLearningHours AS avgmodulecompletedlearninghours, var_artefactCompletedLearningHours AS avgartefactcompletedlearninghours, var_minCompletedLearningHours AS mincompletedlearninghours, var_maxCompletedLearningHours AS maxcompletedlearninghours
        FROM t$tmpjourneyskilldetails;
   
    
    DROP TABLE IF EXISTS t$tblfiltereduserids;
  
    
    DROP TABLE IF EXISTS t$tmpjourneyskilldetails;
   
    
    DROP TABLE IF EXISTS t$tmpjourneyuserdetails;
   
    
    DROP TABLE IF EXISTS t$tmpusermoduledetails;
   
   
    
    DROP TABLE IF EXISTS t$tmpusercompletiondetails;
   
END;
$function$
;