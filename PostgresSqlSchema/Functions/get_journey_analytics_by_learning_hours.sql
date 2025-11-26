CREATE OR REPLACE FUNCTION public.get_journey_analytics_by_learning_hours(par_journeyid integer, par_adminuserid integer DEFAULT NULL::integer, par_includeinactiveusers boolean DEFAULT false)
 RETURNS TABLE(skillid integer, skillname character varying, avgrecommendedlearninghours numeric, journeyrecommendedlearninghours numeric, skillpercentage numeric, minrecommendedlearninghours numeric, maxrecommendedlearinghours numeric)
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_usersCount INTEGER;
    var_recommendedLearningHours NUMERIC(18, 2);
    var_minimumRecommendedLearningHours NUMERIC(18, 2);
    var_maximunRecommendedLearningHours NUMERIC(18, 2);
BEGIN
    CREATE TEMPORARY TABLE t$tblfiltereduserids
    (user_id INTEGER);
   
    INSERT INTO t$tblfiltereduserids
    SELECT
        *
        FROM filter_user_ids(NULL, NULL, NULL, NULL, NULL, par_adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, par_journeyId, par_includeInactiveUsers, NULL, NULL);
	SELECT
        COUNT(1) into var_usersCount
        FROM t$tblfiltereduserids;
	var_recommendedLearningHours:=	  (SELECT
        SUM(target_learning_hours)  
        FROM public.journey_skill_enrollments
        INNER JOIN t$tblfiltereduserids
            ON t$tblfiltereduserids.user_id = journey_skill_enrollments.user_id
        WHERE journey_id = par_journeyId ) var_usersCount;
    CREATE TEMPORARY TABLE t$tmpjourneyskilldetails
    (skillid INTEGER,
        disprzskillid INTEGER,
        skillname TEXT,
        totalrecommendedlearninghrs NUMERIC(18, 2));
    CREATE TEMPORARY TABLE t$tmpjourneyuserdetails
    (userid INTEGER,
        totalrecommendedlearninghrs NUMERIC(18, 2));
    INSERT INTO t$tmpjourneyuserdetails
    SELECT
        t$tblfiltereduserids.user_id, SUM(target_learning_hours)
        FROM public.journey_skill_enrollments
        INNER JOIN t$tblfiltereduserids
            ON t$tblfiltereduserids.user_id = journey_skill_enrollments.user_id
        WHERE journey_id = par_journeyId
        GROUP BY t$tblfiltereduserids.user_id;
    INSERT INTO t$tmpjourneyskilldetails
    SELECT
        s.skill_id, s.disprz_skill_id, s.skill_name, (SELECT
            SUM(target_learning_hours)
            FROM public.journey_skill_enrollments
            INNER JOIN t$tblfiltereduserids
                ON t$tblfiltereduserids.user_id = journey_skill_enrollments.user_id
            WHERE journey_id = par_journeyId AND skill_id = s.skill_id)
        FROM public.journey_skills_plan AS jsp
        INNER JOIN public.skills AS s
            ON jsp.skill_id = s.skill_id
        WHERE jsp.journey_id = par_journeyId;
		 SELECT
        MIN(totalrecommendedlearninghrs) into var_minimumRecommendedLearningHours
        FROM t$tmpjourneyuserdetails;
  SELECT
        MAX(totalrecommendedlearninghrs) into var_maximunRecommendedLearningHours
        FROM t$tmpjourneyuserdetails;
   return query
    SELECT
        skillid, skillname, CAST ((totalrecommendedlearninghrs / var_usersCount) AS NUMERIC(18, 2)) AS avgrecommendedlearninghours, var_recommendedLearningHours AS journeyrecommendedlearninghours, CAST (((CAST ((totalrecommendedlearninghrs / var_usersCount) AS NUMERIC(18, 5)) / var_recommendedLearningHours) * 100) AS NUMERIC(18, 5)) AS skillpercentage, var_minimumRecommendedLearningHours AS minrecommendedlearninghours, var_maximunRecommendedLearningHours AS maxrecommendedlearinghours
        FROM t$tmpjourneyskilldetails;
    
    
    DROP TABLE IF EXISTS t$tblfiltereduserids;
   
    
    DROP TABLE IF EXISTS t$tmpjourneyskilldetails;
  
    
    DROP TABLE IF EXISTS t$tmpjourneyuserdetails;
    
END;
$function$
;