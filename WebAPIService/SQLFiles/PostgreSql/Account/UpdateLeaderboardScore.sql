DROP TABLE IF EXISTS params;

CREATE TEMP TABLE params AS SELECT
  @entityId as entityId, 
        @eventIdentifier AS eventIdentifier, 
        @points as points,
        @userId AS userId,
        @skillId AS skillId;

DO $$

DECLARE 
    leaderBoardLogUpdateCount INT := 0;
    points DOUBLE PRECISION;
    entityId INTEGER;
    userId INTEGER;
    skillId INTEGER;
    eventIdentifier TEXT;
BEGIN
    SELECT * 
    INTO 
        entityId, 
        eventIdentifier, 
        points, 
        userId, 
        skillId 
    FROM 
        params;

    IF eventIdentifier = 'onAttendLiveClass' OR eventIdentifier = 'onWatchRecordingReplay' OR eventIdentifier = 'onAttendLiveClassAndWatchRecordingReplay' THEN
        UPDATE Leaderboard_Log 
        SET Points_Earned = points,
            Updated_On = CURRENT_TIMESTAMP 
        WHERE Event_Entity_Id = entityId 
            AND Event_Identifier = eventIdentifier 
            AND User_Id = userId;
            
        GET DIAGNOSTICS leaderBoardLogUpdateCount = ROW_COUNT;
    END IF;
    
    IF leaderBoardLogUpdateCount = 0 THEN
       INSERT INTO leaderboard_log (
            event_date, 
            event_entity_id, 
            event_identifier, 
            points_earned, 
            points_metadata, 
            updated_on, 
            user_id, 
            skill_id
        )
        SELECT
            CURRENT_TIMESTAMP,
            entityId,
            eventIdentifier,
            points,
            '',
            CURRENT_TIMESTAMP,
            userId,
            skillId
        WHERE eventIdentifier = 'onUserLogin' OR
        NOT EXISTS (
            SELECT 1
            FROM leaderboard_log 
            WHERE user_id = userId 
            AND event_identifier = eventIdentifier 
            AND event_entity_id = entityId
            AND (Skill_Id = skillId OR (Skill_Id IS NULL AND skillId IS NULL))
        );     
    END IF;
    
    IF EXISTS (SELECT 1 FROM Leaderboard WHERE User_Id = userId) THEN
        UPDATE Leaderboard 
        SET Score = Score + points,
            Available_Points = (Score + points - Redeemed_Points),
            Updated_On = CURRENT_TIMESTAMP 
        WHERE User_Id = userId;
    ELSE
        INSERT INTO Leaderboard (
            Score, 
            Available_Points, 
            User_Id, 
            Updated_On, 
            Score_MetaData
        )
        VALUES (
            points, 
            points, 
            userId, 
            CURRENT_TIMESTAMP, 
            ''
        );
    END IF;
END $$;