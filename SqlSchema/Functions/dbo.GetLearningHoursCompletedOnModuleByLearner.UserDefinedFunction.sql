CREATE OR ALTER FUNCTION [dbo].[GetLearningHoursCompletedOnModuleByLearner]
( @UserId INT, @ModuleId INT )
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @timeZone VARCHAR(50) = (
        SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = 13
    );
    
    DECLARE @fullDayHours DECIMAL = 8;
    SET @fullDayHours = (
        SELECT CAST(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) 
        FROM Application_Settings WHERE Setting_Id = 44 
        AND Setting_Value IS NOT NULL AND Setting_Value <> ''
        AND ISJSON(Setting_Value) > 0
    );

    DECLARE @TimeSpent DECIMAL(18,2) = (
        SELECT 
            CASE WHEN MA.Is_Complete = 1
                THEN
                    CASE WHEN M.Module_Type = 4 AND mam.Batch_Id IS NOT NULL
                    THEN
                        NULLIF(dbo.GetCumulativeTimeSpentForClassroom(
                            M.Module_Id,
                            CAST(ISNULL(mam.Batch_Id, 0) AS INT), 
                            @UserId, 
                            @timeZone, 
                            CAST(@fullDayHours AS VARCHAR(10)),
                            NULL, NULL, NULL, NULL
                        ), 0)
                    ELSE
                        M.Module_Est_Time
                    END
                ELSE
                    CASE WHEN M.Module_Type = 4
                    THEN
                        0
                    ELSE
                        CAST((M.Module_Est_Time * MA.Completion_Percentage) / 100 AS INT)
                    END 
            END 
        FROM Modules M
        INNER JOIN Module_Audiences MA ON MA.Module_ID = M.Module_ID AND MA.User_Id = @UserId
        LEFT JOIN Module_Audience_Metadata mam ON MA.Module_ID = mam.Module_Id 
            AND MA.User_Id = mam.User_Id
        WHERE M.Module_ID = @ModuleId
    );

    RETURN @TimeSpent;
END
GO