CREATE OR ALTER TRIGGER [dbo].[TrgAfterUpdate_Leaderboard_Log] 
ON [dbo].[Leaderboard_Log]
FOR UPDATE
AS  
BEGIN
    SET NOCOUNT ON;

    DECLARE @userId INT;  
    DECLARE @eventIdentifier NVARCHAR(400);
    DECLARE @eventDate DATETIME;
    DECLARE @eventDateForTempDeletedTable DATETIME;
    DECLARE @pointsEarned DECIMAL(18,2);
    DECLARE @eventEntityId INT;
    DECLARE @deletedPointsEarned DECIMAL(18,2);
    DECLARE @skillId INT;

    DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR 
        SELECT User_Id, Event_Identifier, Event_Date, Points_Earned, Event_Entity_Id, Skill_Id 
        FROM INSERTED;

    OPEN leaderboard_log_trg_cursor;  
    FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId, @eventIdentifier, @eventDate, @pointsEarned, @eventEntityId, @skillId;

    -- Get timezone offset
    DECLARE @timezoneOffset BIGINT;
    DECLARE @TimezoneName VARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = 13);

    IF NOT EXISTS (SELECT 1 FROM SYS.time_zone_info WHERE name = @TimezoneName)
        SET @timezoneOffset = DATEDIFF(MINUTE, GETUTCDATE(), GETUTCDATE());
    ELSE 
        SET @timezoneOffset = DATEDIFF(MINUTE, GETUTCDATE() AT TIME ZONE @TimezoneName, GETUTCDATE());

    SET @eventDateForTempDeletedTable = @eventDate;
    SET @eventDate = SWITCHOFFSET(@eventDate, @timezoneOffset);

    WHILE @@FETCH_STATUS = 0  
    BEGIN
        DECLARE @skillAggregatesJson VARCHAR(MAX);

        -- Try UPDATE first
        SET @deletedPointsEarned = (
            SELECT Points_Earned 
            FROM DELETED 
            WHERE User_Id = @userId 
              AND Event_Identifier = @eventIdentifier 
              AND Event_Date = @eventDateForTempDeletedTable 
              AND Event_Entity_Id = @eventEntityId
        );

        UPDATE Leaderboard_Monthly_Summary
        SET 
            Points_Earned = ISNULL(Points_Earned, 0.0) + (ISNULL(@pointsEarned, 0.0) - ISNULL(@deletedPointsEarned, 0.0)),
            Updated_On = GETUTCDATE(),
            Skill_Aggregates = CASE 
                WHEN @skillId IS NOT NULL THEN
                    CASE 
                        WHEN Skill_Aggregates IS NULL THEN
                            (SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH)
                        WHEN EXISTS (
                            SELECT skillId 
                            FROM OPENJSON(Skill_Aggregates)
                            WITH (
                                skillId INT '$.skillId',
                                pointsEarned DECIMAL(18,2) '$.pointsEarned'
                            )
                            WHERE skillId = @skillId
                        ) THEN
                            (SELECT 
                                skillId,
                                CASE WHEN skillId = @skillId THEN ISNULL(pointsEarned,0.0) + (ISNULL(@pointsEarned,0.0) - ISNULL(@deletedPointsEarned,0.0)) 
                                     ELSE ISNULL(pointsEarned,0.0) END AS pointsEarned
                             FROM OPENJSON(Skill_Aggregates)
                             WITH (
                                skillId INT '$.skillId',
                                pointsEarned DECIMAL(18,2) '$.pointsEarned'
                             )
                             FOR JSON PATH)
                        ELSE
                            JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
                    END
                ELSE Skill_Aggregates
            END
        WHERE User_Id = @userId 
          AND Year = DATEPART(YEAR, @eventDate) 
          AND Month = DATEPART(MONTH, @eventDate);

        -- If no rows updated, INSERT new record
        IF @@ROWCOUNT = 0
        BEGIN
            BEGIN TRY
                IF @skillId IS NOT NULL
                BEGIN
                    SET @skillAggregatesJson = (SELECT @skillId AS skillId, ISNULL(@pointsEarned, 0.0) AS pointsEarned FOR JSON PATH);
                END

                INSERT INTO Leaderboard_Monthly_Summary (User_Id, Year, Month, Points_Earned, Skill_Aggregates, Updated_On)
                VALUES (@userId, DATEPART(YEAR, @eventDate), DATEPART(MONTH, @eventDate), 
                        ISNULL(@pointsEarned, 0.0), @skillAggregatesJson, GETUTCDATE());
            END TRY
            BEGIN CATCH
                -- If duplicate key error (2627), ignore it as another thread already inserted
                IF ERROR_NUMBER() = 2627
                BEGIN
                    -- Retry the UPDATE since the record now exists
                    UPDATE Leaderboard_Monthly_Summary
                    SET 
                        Points_Earned = ISNULL(Points_Earned, 0.0) + (ISNULL(@pointsEarned, 0.0) - ISNULL(@deletedPointsEarned, 0.0)),
                        Updated_On = GETUTCDATE(),
                        Skill_Aggregates = CASE 
                            WHEN @skillId IS NOT NULL THEN
                                CASE 
                                    WHEN Skill_Aggregates IS NULL THEN
                                        (SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH)
                                    WHEN EXISTS (
                                        SELECT skillId 
                                        FROM OPENJSON(Skill_Aggregates)
                                        WITH (
                                            skillId INT '$.skillId',
                                            pointsEarned DECIMAL(18,2) '$.pointsEarned'
                                        )
                                        WHERE skillId = @skillId
                                    ) THEN
                                        (SELECT 
                                            skillId,
                                            CASE WHEN skillId = @skillId THEN ISNULL(pointsEarned,0.0) + (ISNULL(@pointsEarned,0.0) - ISNULL(@deletedPointsEarned,0.0)) 
                                                 ELSE ISNULL(pointsEarned,0.0) END AS pointsEarned
                                         FROM OPENJSON(Skill_Aggregates)
                                         WITH (
                                            skillId INT '$.skillId',
                                            pointsEarned DECIMAL(18,2) '$.pointsEarned'
                                         )
                                         FOR JSON PATH)
                                    ELSE
                                        JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
                                END
                            ELSE Skill_Aggregates
                        END
                    WHERE User_Id = @userId 
                      AND Year = DATEPART(YEAR, @eventDate) 
                      AND Month = DATEPART(MONTH, @eventDate);
                END
                ELSE
                    THROW;
            END CATCH
        END

        FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId, @eventIdentifier, @eventDate, @pointsEarned, @eventEntityId, @skillId;
    END

    CLOSE leaderboard_log_trg_cursor;  
    DEALLOCATE leaderboard_log_trg_cursor;
END
GO