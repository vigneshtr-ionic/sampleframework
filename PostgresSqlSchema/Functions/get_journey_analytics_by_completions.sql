CREATE OR REPLACE FUNCTION public.get_journey_analytics_by_completions(par_journeyid integer DEFAULT NULL::integer, par_adminuserid integer DEFAULT NULL::integer, par_includeinactiveusers boolean DEFAULT false)
 RETURNS TABLE(userid integer, timespent integer, targetlearninghours numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    CREATE TEMPORARY TABLE t$tblfiltereduserids
    (user_id INTEGER);
     
    INSERT INTO t$tblfiltereduserids
    SELECT
        *
       from public.filter_user_ids(NULL, NULL, NULL, NULL, NULL, par_adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, par_journeyId, par_includeInactiveUsers, NULL, NULL);
    CREATE TEMPORARY TABLE t$tmptargetskillscores
    (userid INTEGER,
        targetlearninghours NUMERIC(18, 2));
    INSERT INTO t$tmptargetskillscores
    SELECT
        journey_skill_enrollments.user_id, COALESCE(SUM(target_learning_hours), 0)
        FROM public.journey_skill_enrollments
        INNER JOIN t$tblfiltereduserids
            ON t$tblfiltereduserids.user_id = journey_skill_enrollments.user_id
        WHERE journey_id = par_journeyId
        GROUP BY journey_skill_enrollments.user_id;
    return query
    SELECT
        journey_users.user_id AS userid, (public.get_learning_hours_completed_on_journey_by_learner(journey_users.user_id, par_journeyId) / 60) AS timespent, targetlearninghours
        FROM public.journey_users
        INNER JOIN t$tblfiltereduserids
            ON t$tblfiltereduserids.user_id = journey_users.user_id
        JOIN t$tmptargetskillscores
            ON journey_users.user_id = t$tmptargetskillscores.userid
        WHERE journey_id = par_journeyId;
   
    
    DROP TABLE IF EXISTS t$tblfiltereduserids;
   
   
    DROP TABLE IF EXISTS t$tmptargetskillscores;
   
END;
$function$
;