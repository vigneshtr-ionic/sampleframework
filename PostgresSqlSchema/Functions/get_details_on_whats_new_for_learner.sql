CREATE OR REPLACE FUNCTION public.get_details_on_whats_new_for_learner(par_userid integer, INOUT p_refcur refcursor, INOUT p_refcur_2 refcursor, INOUT p_refcur_3 refcursor, INOUT p_refcur_4 refcursor, INOUT p_refcur_5 refcursor, INOUT p_refcur_6 refcursor, INOUT p_refcur_7 refcursor)
 RETURNS record
 LANGUAGE plpgsql
AS $function$
/* -- End of Script 40 */
DECLARE
    var_lastDate TIMESTAMP WITHOUT TIME ZONE;
    var_prevDate TIMESTAMP WITHOUT TIME ZONE;
BEGIN
    /* total skills and my skills count */
    OPEN p_refcur FOR
    SELECT
        COUNT(DISTINCT skills.skill_id) AS total_skills, COALESCE(SUM(CASE
            WHEN (sku.user_id = par_userID AND sku.user_context_id = 2) THEN 1
            ELSE 0
        END), 0) AS my_skills_count
        FROM public.skills
        INNER JOIN public.skill_users_mapping AS sku
            ON skills.skill_id = sku.skill_id;
    /* journey details */
    
     OPEN p_refcur_2 FOR
    SELECT DATA.Journey_Id,
               COUNT(DATA.Module_ID) AS Module_Count,
    		   COALESCE(SUM(CASE WHEN DATA.Is_Complete = 1 THEN 1
    						     ELSE 0
    					    END), 0) AS Completed_Modules_Count
    	FROM (
    		-- Std Journey (Type = 1) query
    		SELECT ju.Journey_Id as Journey_Id, ma.Module_ID, ma.Is_Complete
    		FROM Journey_Users AS ju
    		INNER JOIN Learner_Journeys J ON J.Journey_Id = ju.Journey_Id
    		INNER JOIN Journey_Modules AS jm ON ju.Journey_Id = jm.Journey_Id
    		LEFT OUTER JOIN Module_Audiences as ma ON ma.Module_ID = jm.Module_Id
    		AND ma.User_Id = ju.User_Id
    		WHERE ju.User_Id = par_userid AND J.Journey_Type = 1
    		UNION
    		-- Adaptive Journey (Type = 2) query
    		SELECT ju.Journey_Id as Journey_Id, 1, 0
    		FROM Journey_Users AS ju
    		INNER JOIN Learner_Journeys J ON J.Journey_Id = ju.Journey_Id
    		WHERE ju.User_Id = par_userid AND J.Journey_Type = 2 AND (Journey_MetaData->'isPublished')::boolean=true
    	) DATA
    	GROUP BY DATA.Journey_Id;
   
    /* Teams details */
    CREATE TEMPORARY TABLE t$myteamids
    (team_id INTEGER);
    INSERT INTO t$myteamids
    SELECT DISTINCT
        team_id
        FROM public.teams
        WHERE (created_by = par_userID OR team_id IN (SELECT
            team_id
            FROM public.team_members
            WHERE member_id = par_userID AND member_status = 2)) AND is_disabled != 1;
    OPEN p_refcur_3 FOR
    SELECT
        COUNT(DISTINCT teams.team_id) AS count, member_status AS memberstatus
        FROM public.teams
        INNER JOIN public.team_members AS tm
            ON tm.team_id = teams.team_id
        WHERE is_disabled != 1 AND tm.member_id = par_userID
        GROUP BY member_status;
    OPEN p_refcur_4 FOR
    SELECT
        COUNT(*) AS team_members_enrollment_count
        FROM public.module_audiences
        WHERE user_id IN (SELECT DISTINCT
            member_id
            FROM public.team_members
            WHERE team_id IN (SELECT
                team_id
                FROM t$myteamids) AND member_id != par_userID AND member_status = 2) AND ((extract(day  from CURRENT_TIMESTAMP - published_on::TIMESTAMP ) <= 7) OR (extract(day from  CURRENT_TIMESTAMP - completed_on::TIMESTAMP) <= 7));
    /* Leaderboard points earned since last login */
    SELECT
        event_date
        INTO var_lastDate
        FROM public.leaderboard_log
        WHERE user_id = par_userID AND LOWER(event_identifier) = LOWER('onUserLogin')
        ORDER BY event_date DESC NULLS LAST
        LIMIT 1;
    SELECT
        event_date
        INTO var_prevDate
        FROM public.leaderboard_log
        WHERE user_id = par_userID AND LOWER(event_identifier) = LOWER('onUserLogin')
        ORDER BY event_date DESC NULLS LAST
        OFFSET 1 LIMIT 1;

    IF var_prevDate IS NOT NULL THEN
        OPEN p_refcur_5 FOR
        SELECT
            COALESCE(SUM(points_earned), 0) AS leaderboard_points_earned
            FROM public.leaderboard_log
            WHERE user_id = par_userID AND event_date > var_prevDate AND event_date <= var_lastDate;
    /* Current Login date */
    ELSE
        OPEN p_refcur_5 FOR
        SELECT
            score AS leaderboard_points_earned
            FROM public.leaderboard
            WHERE user_id = par_userID;
    END IF;
    /* Buzz Posts */
    /* Buzz Posts Temp table */
    CREATE TEMPORARY TABLE t$tmpbuzzposts
    (buzzpostid INTEGER NOT NULL,
        buzzpostcontent TEXT NOT NULL,
        buzzpostcontextid INTEGER NOT NULL,
        buzzpostsharetype INTEGER NOT NULL,
        buzzpostcontexttype INTEGER NOT NULL,
        buzzposttype INTEGER NOT NULL,
        buzzpostmetadata TEXT NOT NULL,
        createdon TIMESTAMP WITHOUT TIME ZONE NOT NULL,
        updatedon TIMESTAMP WITHOUT TIME ZONE NOT NULL,
        createdby INTEGER NOT NULL,
        status INTEGER NOT NULL,
        viewcount INTEGER NOT NULL,
        audioreplycount INTEGER NOT NULL,
        videoreplycount INTEGER NOT NULL,
        textreplycount INTEGER NOT NULL,
        attachmentsjson TEXT,
        isunread NUMERIC(1, 0) NOT NULL,
        authorprofileimage VARCHAR(500),
        commentedtext TEXT,
        contextname VARCHAR(200),
        businessrolename VARCHAR(200));
    /* Get All Buzz Posts with Count */
   
    INSERT INTO t$tmpbuzzposts
    SELECT
        *
        FROM public.get_buzzposts_for_corp(par_userID, NULL, NULL, 1, 0, 100, 0, 1, NULL, NULL, NULL, 0, 0, 0, NULL, 0);
    /* Get Buzz Post Counts Based On Share Type */
    OPEN p_refcur_6 FOR
    SELECT
        buzzpostsharetype AS buzzpostsharetype, COUNT(*) AS count
        FROM t$tmpbuzzposts
        WHERE extract(day from CURRENT_TIMESTAMP -  updatedon::TIMESTAMP) <= 7 AND isunread = 1 AND (createdby != par_userID OR (textreplycount > 0 OR audioreplycount > 0 OR videoreplycount > 0))
        GROUP BY buzzpostsharetype;
    /* Other Team Counts */
    OPEN p_refcur_7 FOR
    SELECT
        COUNT(team_id)
        FROM public.teams
        WHERE team_id NOT IN (SELECT
            team_id
            FROM t$myteamids);
    
    
    DROP TABLE IF EXISTS t$myteamids;
   
    
    DROP TABLE IF EXISTS t$tmpbuzzposts;
   
END;
$function$
;