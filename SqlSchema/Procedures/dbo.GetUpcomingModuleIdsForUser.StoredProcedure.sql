SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:		Arun J
-- Create date: 27th April 2020
-- Description:	Returns all the upcoming live and classroom modules for a given user id
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[GetUpcomingModuleIdsForUser] 
	-- Add the parameters for the stored procedure here
	@userId int
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
    SET NOCOUNT ON;

    -- **HIGHLY OPTIMIZED**: Pre-filter and use temp tables with indexes
    CREATE TABLE #UserEnrolledBatches (
        BatchId INT NOT NULL
    );
    CREATE CLUSTERED INDEX IX_UserEnrolledBatches ON #UserEnrolledBatches (BatchId);

    CREATE TABLE #UserEnrolledModules (
        ModuleId INT NOT NULL
    );
    CREATE CLUSTERED INDEX IX_UserEnrolledModules ON #UserEnrolledModules (ModuleId);

    -- Get user's enrolled batches
    INSERT INTO #UserEnrolledBatches (BatchId)
    SELECT DISTINCT Batch_Id
    FROM Module_Audience_Metadata
    WHERE User_Id = @userId AND Batch_Id IS NOT NULL;

    -- Get user's enrolled modules (for live modules)
    INSERT INTO #UserEnrolledModules (ModuleId)
    SELECT DISTINCT Module_Id
    FROM Module_Audience_Metadata
    WHERE User_Id = @userId;

    -- **OPTIMIZED**: Main query with JOINs instead of EXISTS
    SELECT DISTINCT m.Module_ID 
    FROM Modules m
        -- Pre-filter available classroom batches
        LEFT JOIN (
            SELECT DISTINCT mb.Module_Id
            FROM Module_Batches mb
                LEFT JOIN #UserEnrolledBatches ueb ON mb.batch_id = ueb.BatchId
            WHERE mb.Batch_Status IN (2, 4)
                AND mb.Batch_Status != 1
                AND ISJSON(ISNULL(mb.Batch_MetaData, '')) = 1
                AND (
                    (
                        CAST(JSON_VALUE(mb.Batch_MetaData,'$.isNominationBatch') AS BIT) = 1
                        AND mb.Batch_Start_Date > GETUTCDATE()
                    )
                    OR
                    (
                        CAST(JSON_VALUE(mb.Batch_MetaData,'$.isNominationBatch') AS BIT) = 0
                        AND JSON_VALUE(mb.Batch_MetaData, '$.registrationClosingDate') > GETUTCDATE()
                    )
                )
                AND ueb.BatchId IS NULL -- User not enrolled in this batch
        ) available_classroom ON m.Module_ID = available_classroom.Module_Id AND m.Module_Type = 4
        
        -- Check live module enrollment
        LEFT JOIN #UserEnrolledModules uem ON m.Module_ID = uem.ModuleId AND m.Module_Type = 2
    
    WHERE m.Allow_Self_Enrollment = 1
        AND m.Module_Author != @userId
        AND (
            -- Classroom modules with available batches
            (
                m.Module_Type = 4
                AND m.Module_State IN (2, 4)
                AND available_classroom.Module_Id IS NOT NULL
            )
            OR
            -- Live modules not enrolled and scheduled in future
            (
                m.Module_Type = 2
                AND m.Module_Metadata IS NOT NULL
                AND ISJSON(m.Module_Metadata) = 1
                AND ISDATE(JSON_VALUE(m.Module_Metadata, '$.scheduledDate')) = 1
                AND JSON_VALUE(m.Module_Metadata, '$.scheduledDate') > GETUTCDATE()
                AND uem.ModuleId IS NULL -- User not enrolled
            )
        );

    -- Clean up
    DROP TABLE #UserEnrolledBatches;
    DROP TABLE #UserEnrolledModules;
END
GO
