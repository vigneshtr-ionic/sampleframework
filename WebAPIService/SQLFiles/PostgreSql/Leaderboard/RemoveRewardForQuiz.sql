DROP TABLE IF EXISTS tblParams;
SELECT @moduleId AS moduleId, @userId AS userId, @quizId AS quizId
INTO tblParams;
DO $$
DECLARE
    module_points NUMERIC(18, 2);
    activity_points NUMERIC(18, 2);
    total_points NUMERIC(18, 2);
	v_moduleId INT;
	v_userId INT;
	v_quizId INT;
BEGIN
	SELECT moduleId, userId, quizId INTO v_moduleId, v_userId, v_quizId FROM tblParams LIMIT 1; 
    -- Calculate module points
    SELECT COALESCE(SUM(COALESCE(points_earned, 0)), 0)
    INTO module_points
    FROM leaderboard_log
    WHERE event_identifier IN ('onSelfPacedModuleCompleted', 'onearlySelfPacedModuleCompletion')
      AND user_id = v_userId
      AND event_entity_id = v_moduleId;

    -- Calculate activity points
    SELECT COALESCE(SUM(COALESCE(points_earned, 0)), 0)
    INTO activity_points
    FROM leaderboard_log
    WHERE event_identifier IN ('onQuizActivityPassCompleted', 'onQuizActivityFailCompleted')
      AND user_id = v_userId
      AND event_entity_id = v_quizId;

    -- Calculate total points
    total_points := COALESCE(module_points, 0) + COALESCE(activity_points, 0);

    -- If there are any points to update
    IF total_points > 0 THEN
        -- Update the leaderboard
        UPDATE leaderboard
        SET 
            score = score - total_points,
            available_points = score - total_points,
            updated_on = current_timestamp AT TIME ZONE 'UTC'
        WHERE user_id = v_userId;

        -- Delete relevant logs from leaderboard_log
        DELETE FROM leaderboard_log
        WHERE event_identifier IN ('onSelfPacedModuleCompleted', 'onearlySelfPacedModuleCompletion')
          AND user_id = v_userId
          AND event_entity_id = v_moduleId;

        DELETE FROM leaderboard_log
        WHERE event_identifier IN ('onQuizActivityPassCompleted', 'onQuizActivityFailCompleted')
          AND user_id = v_userId
          AND event_entity_id = v_quizId;
    END IF;
END $$;