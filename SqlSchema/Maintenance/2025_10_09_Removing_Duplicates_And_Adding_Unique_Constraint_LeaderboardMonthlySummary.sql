BEGIN TRANSACTION;

BEGIN TRY
    -- Step 1: Check if there are any duplicates first
    DECLARE @DuplicateCount INT = (
        SELECT COUNT(*) FROM (
            SELECT User_Id, Year, Month
            FROM Leaderboard_Monthly_Summary
            GROUP BY User_Id, Year, Month
            HAVING COUNT(*) > 1
        ) duplicates
    );

    -- Early exit if no duplicates found
    IF @DuplicateCount = 0
    BEGIN
        PRINT 'No duplicate records found in Leaderboard_Monthly_Summary table. Nothing to fix.';
        COMMIT TRANSACTION;
        RETURN;
    END

    PRINT 'Found ' + CAST(@DuplicateCount AS VARCHAR) + ' user/month combinations with duplicates. Proceeding with fix...';

    -- Step 2: Get timezone offset
    DECLARE @timezoneOffset BIGINT;
    DECLARE @TimezoneName VARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = 13);

    IF NOT EXISTS (SELECT 1 FROM SYS.time_zone_info WHERE name = @TimezoneName)
        SET @timezoneOffset = DATEDIFF(MINUTE, GETUTCDATE(), GETUTCDATE());
    ELSE 
        SET @timezoneOffset = DATEDIFF(MINUTE, GETUTCDATE() AT TIME ZONE @TimezoneName, GETUTCDATE());

    -- Step 3: Create temp table with users who have duplicates
    SELECT DISTINCT User_Id, Year, Month
    INTO #DuplicateUserMonths
    FROM (
        SELECT User_Id, Year, Month, COUNT(*) as DuplicateCount
        FROM Leaderboard_Monthly_Summary
        GROUP BY User_Id, Year, Month
        HAVING COUNT(*) > 1
    ) duplicates;

    -- Step 4: Delete ALL duplicate records (we'll recreate them correctly)
    DELETE lms
    FROM Leaderboard_Monthly_Summary lms
    INNER JOIN #DuplicateUserMonths dum ON lms.User_Id = dum.User_Id 
        AND lms.Year = dum.Year 
        AND lms.Month = dum.Month;

    PRINT 'Deleted duplicate records';

    -- Step 5: Recompute and insert correct monthly summaries for affected users
    INSERT INTO Leaderboard_Monthly_Summary (User_Id, Year, Month, Points_Earned, Skill_Aggregates, Updated_On)
    SELECT 
        ll.User_Id,
        DATEPART(YEAR, SWITCHOFFSET(ll.Event_Date, @timezoneOffset)) as Year,
        DATEPART(MONTH, SWITCHOFFSET(ll.Event_Date, @timezoneOffset)) as Month,
        SUM(ll.Points_Earned) as Points_Earned,
        CASE 
            WHEN COUNT(CASE WHEN ll.Skill_Id IS NOT NULL THEN 1 END) > 0 THEN
                (SELECT 
                    Skill_Id as skillId,
                    SUM(Points_Earned) as pointsEarned
                 FROM Leaderboard_Log ll2
                 WHERE ll2.User_Id = ll.User_Id
                   AND DATEPART(YEAR, SWITCHOFFSET(ll2.Event_Date, @timezoneOffset)) = DATEPART(YEAR, SWITCHOFFSET(ll.Event_Date, @timezoneOffset))
                   AND DATEPART(MONTH, SWITCHOFFSET(ll2.Event_Date, @timezoneOffset)) = DATEPART(MONTH, SWITCHOFFSET(ll.Event_Date, @timezoneOffset))
                   AND ll2.Skill_Id IS NOT NULL
                 GROUP BY Skill_Id
                 FOR JSON PATH)
            ELSE NULL
        END as Skill_Aggregates,
        GETUTCDATE() as Updated_On
    FROM Leaderboard_Log ll
    INNER JOIN #DuplicateUserMonths dum ON dum.User_Id = ll.User_Id
        AND dum.Year = DATEPART(YEAR, SWITCHOFFSET(ll.Event_Date, @timezoneOffset))
        AND dum.Month = DATEPART(MONTH, SWITCHOFFSET(ll.Event_Date, @timezoneOffset))
    GROUP BY ll.User_Id, 
             DATEPART(YEAR, SWITCHOFFSET(ll.Event_Date, @timezoneOffset)), 
             DATEPART(MONTH, SWITCHOFFSET(ll.Event_Date, @timezoneOffset));

    PRINT 'Recomputed monthly summaries from log data';

    -- Step 6: Add unique constraint to prevent future duplicates
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UK_Leaderboard_Monthly_Summary_User_Year_Month')
    BEGIN
        ALTER TABLE Leaderboard_Monthly_Summary
        ADD CONSTRAINT UK_Leaderboard_Monthly_Summary_User_Year_Month 
        UNIQUE (User_Id, Year, Month);
        PRINT 'Added unique constraint';
    END
    ELSE
    BEGIN
        PRINT 'Unique constraint already exists';
    END

    -- Step 7: Final verification
    DECLARE @RemainingDuplicates INT = (
        SELECT COUNT(*) FROM (
            SELECT User_Id, Year, Month
            FROM Leaderboard_Monthly_Summary
            GROUP BY User_Id, Year, Month
            HAVING COUNT(*) > 1
        ) remaining_duplicates
    );
    
    IF @RemainingDuplicates = 0
        PRINT 'SUCCESS: All duplicates have been resolved!';
    ELSE
        PRINT 'WARNING: ' + CAST(@RemainingDuplicates AS VARCHAR) + ' duplicates still remain';

    -- Clean up temp table
    DROP TABLE #DuplicateUserMonths;

    PRINT 'Transaction completed successfully';
    COMMIT TRANSACTION;

END TRY
BEGIN CATCH
    PRINT 'Error occurred: ' + ERROR_MESSAGE();
    
    -- Clean up temp table if it exists
    IF OBJECT_ID('tempdb..#DuplicateUserMonths') IS NOT NULL
        DROP TABLE #DuplicateUserMonths;
    
    ROLLBACK TRANSACTION;
    THROW;
END CATCH