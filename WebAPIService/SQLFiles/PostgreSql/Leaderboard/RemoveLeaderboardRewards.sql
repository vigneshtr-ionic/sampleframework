DROP TABLE IF EXISTS tblParams;
SELECT @moduleId AS moduleId, @userId AS userId, @assignmentId AS assignmentId
INTO tblParams;
DO $$
DECLARE
    is_complete BOOLEAN;
    module_points NUMERIC(18, 2);
    activity_points NUMERIC(18, 2);
    total_points NUMERIC(18, 2);
	v_moduleId INT;
	v_userId INT;
	v_assignmentId INT;
	moduleCertificate INT := 1;
BEGIN
	SELECT moduleId, userId, assignmentId INTO v_moduleId, v_userId, v_assignmentId FROM tblParams LIMIT 1; 
    -- Check if the module is complete
    SELECT ma.is_complete
    INTO is_complete
    FROM module_audiences ma
    WHERE ma.module_id = v_moduleId AND ma.user_id = v_userId;

    -- If the module is complete, delete the user certificate
    IF is_complete THEN
        DELETE FROM user_certificates
        WHERE user_id = v_userId
          AND certificate_type = moduleCertificate
          AND certificate_entity_id = v_moduleId;
    END IF;

    -- Calculate module points
    SELECT COALESCE(SUM(points_earned), 0)
    INTO module_points
    FROM leaderboard_log
    WHERE event_identifier IN ('onSelfPacedModuleCompleted', 'onearlySelfPacedModuleCompletion')
      AND user_id = v_userId
      AND event_entity_id = v_moduleId;

    -- Calculate activity points
    SELECT COALESCE(SUM(points_earned), 0)
    INTO activity_points
    FROM leaderboard_log
    WHERE event_identifier = 'onAssignmentActivityCompleted'
      AND user_id = v_userId
      AND event_entity_id = v_assignmentId;

    -- Calculate total points
    total_points := COALESCE(module_points, 0) + COALESCE(activity_points, 0);

    -- If there are any points to update
    IF total_points > 0 THEN
        -- Update the leaderboard
        UPDATE leaderboard
        SET
            score = score - (module_points + activity_points),
            available_points = score - (module_points + activity_points),
            updated_on = current_timestamp AT TIME ZONE 'UTC'
        WHERE user_id = v_userId;

        -- Delete relevant logs from leaderboard_log
        DELETE FROM leaderboard_log
        WHERE event_identifier IN ('onSelfPacedModuleCompleted', 'onearlySelfPacedModuleCompletion')
          AND user_id = v_userId
          AND event_entity_id = v_moduleId;

        DELETE FROM leaderboard_log
        WHERE event_identifier = 'onAssignmentActivityCompleted'
          AND user_id = v_userId
          AND event_entity_id = v_assignmentId;
    END IF;
END $$;