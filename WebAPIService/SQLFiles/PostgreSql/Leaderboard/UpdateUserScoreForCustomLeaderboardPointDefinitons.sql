DROP TABLE IF EXISTS tblParams;
DROP TABLE IF EXISTS tblResult;

SELECT 
@EventId AS eventId,
@UserId AS userId, 
@EventDate AS eventDate, 
@PointsEarned AS pointsEarned,
@PointsMetaData AS pointsMetaData
INTO tblParams;

DO $$
DECLARE
    v_event_id INT;
    v_user_id INT;
    v_event_date TIMESTAMPTZ;
    v_event_name TEXT;
    v_existing_user_score NUMERIC(18, 2);
    v_points_earned NUMERIC(18, 2);
    v_points_metadata TEXT;
    v_rowcount INT;
BEGIN
	SELECT eventId, userId, eventDate, COALESCE(pointsEarned, 0.0), COALESCE(pointsMetaData, '') INTO v_event_id, v_user_id, v_event_date, v_points_earned, v_points_metadata FROM tblParams LIMIT 1; 

    IF EXISTS (
        SELECT 1
        FROM constants_leaderboard_point_definitions
        WHERE event_id = v_event_id
    ) THEN
        -- Get the event name
        SELECT COALESCE(event_name, '')
        INTO v_event_name
        FROM constants_leaderboard_point_definitions
        WHERE event_id = v_event_id;

        -- Check if the log entry already exists
        IF EXISTS (
            SELECT 1
            FROM leaderboard_log
            WHERE event_entity_id = v_event_id
              AND user_id = v_user_id
              AND event_identifier = v_event_name
              AND event_date = v_event_date
        ) THEN
            -- Get the existing user score
            SELECT COALESCE(points_earned, 0)
            INTO v_existing_user_score
            FROM leaderboard_log
            WHERE event_entity_id = v_event_id
              AND user_id = v_user_id
              AND event_identifier = v_event_name
              AND event_date = v_event_date;

            -- Update the existing log entry
            UPDATE leaderboard_log
            SET
                updated_on = current_timestamp AT TIME ZONE 'UTC',
                points_earned = v_points_earned,
                points_metadata = v_points_metadata
            WHERE event_entity_id = v_event_id
              AND user_id = v_user_id
              AND event_identifier = v_event_name
              AND event_date = v_event_date;

            -- Get the number of rows affected
            GET DIAGNOSTICS v_rowcount = ROW_COUNT;

            -- Check if the user exists in the leaderboard
            IF EXISTS (
                SELECT user_id
                FROM leaderboard
                WHERE user_id = v_user_id
            ) THEN
                -- Update the leaderboard
                UPDATE leaderboard
                SET
                    score = score - v_existing_user_score + v_points_earned,
                    available_points = (score - v_existing_user_score + v_points_earned) - COALESCE(redeemed_points, 0.0),
                    updated_on = current_timestamp AT TIME ZONE 'UTC',
                    score_metadata = v_points_metadata
                WHERE user_id = v_user_id;

                -- Get the number of rows affected
                GET DIAGNOSTICS v_rowcount = ROW_COUNT;
            ELSE
                -- Insert a new leaderboard entry
                INSERT INTO leaderboard (
                    score,
                    available_points,
                    user_id,
                    updated_on,
                    score_metadata
                ) VALUES (
                    v_points_earned,
                    v_points_earned,
                    v_user_id,
                    current_timestamp AT TIME ZONE 'UTC',
                    v_points_metadata
                );

                -- Get the number of rows affected
                GET DIAGNOSTICS v_rowcount = ROW_COUNT;
            END IF;
        ELSE
            -- Insert a new log entry
            INSERT INTO leaderboard_log (
                event_date,
                event_entity_id,
                event_identifier,
                points_earned,
                points_metadata,
                updated_on,
                user_id
            ) VALUES (
                v_event_date,
                v_event_id,
                v_event_name,
                v_points_earned,
                v_points_metadata,
                current_timestamp AT TIME ZONE 'UTC',
                v_user_id
            );

            -- Get the number of rows affected
            GET DIAGNOSTICS v_rowcount = ROW_COUNT;

            -- Check if the user exists in the leaderboard
            IF EXISTS (
                SELECT user_id
                FROM leaderboard
                WHERE user_id = v_user_id
            ) THEN
                -- Update the leaderboard
                UPDATE leaderboard
                SET
                    score = score + v_points_earned,
                    available_points = (score + v_points_earned) - COALESCE(redeemed_points, 0.0),
                    updated_on = current_timestamp AT TIME ZONE 'UTC',
                    score_metadata = v_points_metadata
                WHERE user_id = v_user_id;

                -- Get the number of rows affected
                GET DIAGNOSTICS v_rowcount = ROW_COUNT;
            ELSE
                -- Insert a new leaderboard entry
                INSERT INTO leaderboard (
                    score,
                    available_points,
                    user_id,
                    updated_on,
                    score_metadata
                ) VALUES (
                    v_points_earned,
                    v_points_earned,
                    v_user_id,
                    current_timestamp AT TIME ZONE 'UTC',
                    v_points_metadata
                );

                -- Get the number of rows affected
                GET DIAGNOSTICS v_rowcount = ROW_COUNT;
            END IF;
        END IF;
    END IF;

		CREATE TEMP TABLE tblResult AS
		SELECT v_rowcount as affectedRowCount;
END $$;
SELECT affectedRowCount FROM tblResult;