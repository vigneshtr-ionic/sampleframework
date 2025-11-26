CREATE OR ALTER FUNCTION [dbo].[GetActualTimeSpentForClassroom]
(
    @moduleId INT,
    @batchId INT,
    @userId INT
)
RETURNS INT
AS
BEGIN
    DECLARE @TotalTimeSpent INT;
    DECLARE @msteamD INT = 50004
    DECLARE @gameinar INT = 50002
    DECLARE @Gmeet INT = 50005
    DECLARE @isStrictSchedule BIT, @isBasicGmeet BIT
    DECLARE @systemConfig INT = 42
    DECLARE @manualAttendanceUpdate INT = 1;

    -- Get configuration values once
    SELECT @isStrictSchedule = JSON_VALUE(Setting_Value, '$.clientDefaults.isStrictSchedule') 
    FROM Application_Settings 
    WHERE setting_ID = @systemConfig;
    
    SELECT @isBasicGmeet = CAST(ISNULL(JSON_VALUE(Meta_Data,'$.isBasicGmeet'),0) AS BIT) 
    FROM MOOC_Partners 
    WHERE Partner_Id = @Gmeet;

    -- Calculate total time spent directly without the CTE
    SELECT 
    @TotalTimeSpent = ISNULL(
        SUM(
            CASE
                WHEN lst.Entity_ID IS NOT NULL AND ((lsem.Live_Session_Provider_Type = @Gmeet AND @isBasicGmeet = 1)
                      OR (lsem.Live_Session_Provider_Type = @msteamD AND bs.Attendance_Sync_Type = @manualAttendanceUpdate))
                     THEN 
                        CASE 
                            WHEN mspl.Attendance = 0 
                                THEN CAST((DATEDIFF(SECOND, bs.Session_Start_Date, bs.Session_End_Date)) / 60 AS DECIMAL(18,2))
                            ELSE 0 
                        END

                WHEN lst.Entity_ID IS NOT NULL
                     AND JSON_VALUE(lst.Audience_Metadata, '$.sessionAttendedDuration') IS NOT NULL
                     AND TRY_CAST(JSON_VALUE(lst.Audience_Metadata, '$.sessionAttendedDuration') AS DECIMAL(18,2)) > 0
                    THEN ROUND(CAST(JSON_VALUE(lst.Audience_Metadata, '$.sessionAttendedDuration') AS DECIMAL(18,2)), 0)

                WHEN ISNULL(mspl.Attendance, mpl.Attendance) = 0 THEN
                    CASE
                        WHEN bs.Module_SessionRecord_Id IS NOT NULL 
                            THEN CAST((DATEDIFF(SECOND, bs.Session_Start_Date, bs.Session_End_Date)) / 60 AS DECIMAL(18,2))
                        ELSE CAST((DATEDIFF(SECOND, mb.Batch_Start_Date, mb.Batch_End_Date)) / 60 AS DECIMAL(18,2))
                    END

                ELSE 0
            END
        ),
        0
    )
    FROM Module_Batches mb
    LEFT JOIN Module_Session_Participation_Log mspl 
        ON mspl.Module_Id = @moduleId 
        AND mspl.Batch_Id = @batchId 
        AND mspl.User_Id = @userId
    LEFT JOIN Module_Participation_Log mpl 
        ON mpl.Module_Id = @moduleId 
        AND mpl.Batch_Id = @batchId 
        AND mpl.User_Id = @userId
    LEFT JOIN Batch_Sessions bs 
        ON bs.Batch_id = mb.Batch_Id 
        AND mb.Module_Id = bs.Module_Id 
        AND (bs.Module_SessionRecord_Id = mspl.Session_Id OR mspl.Session_Id IS NULL)
    LEFT JOIN Live_Session_To_Entity_Mappings lsem 
        ON bs.Module_SessionRecord_Id = lsem.Entity_Id
    LEFT JOIN Live_Session_To_Entity_Module_Audiences lst 
        ON bs.Module_SessionRecord_Id = lst.Entity_ID 
        AND lst.User_Id = @userId
    WHERE
        mb.Module_Id = @moduleId AND
        mb.Batch_Id = @batchId AND
        mb.Batch_Status = 3;

    RETURN @TotalTimeSpent;
END;
GO
