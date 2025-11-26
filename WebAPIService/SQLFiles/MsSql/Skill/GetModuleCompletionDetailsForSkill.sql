
--  DECLARE @skillId INT = 180;
--  DECLARE @selfpacedModuleType INT = 1;
--  DECLARE @liveModuleType INT = 2;
--  DECLARE @classroomModuleType INT = 4;
--  DECLARE @moocModuleType INT = 3;

DECLARE @totalTimeSpent As nvarchar(max) 
DECLARE @isNewTimeSpentReportEnabled BIT
SET @isNewTimeSpentReportEnabled = (SELECT 
        CAST(ISNULL(JSON_VALUE(Setting_value,'$.selfpacedModuleConfig.isNewTimeSpentReportEnabled'),0) AS BIT) 
    FROM Application_Settings 
                                where Setting_Id= 44)

SELECT
    M.Module_Type AS moduleType,
    SUM(
        CASE
            WHEN M.Module_Type = @selfpacedModuleType AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time)
                THEN CASE WHEN @isNewTimeSpentReportEnabled = 1 THEN NULLIF(Cumulative_Time_Spent, 0) ELSE (2 * Module_Est_Time) END
            WHEN ((M.Module_Type = @selfpacedModuleType) OR M.Module_Type = @liveModuleType)
                THEN NULLIF(Cumulative_Time_Spent, 0)
            -- Classroom module logic - now uses normalized participation data
            WHEN M.Module_Type = @classroomModuleType 
                AND mam.Module_ID IS NOT NULL
                AND MA.Is_Complete = 1
                THEN NULLIF(dbo.GetTimeSpentOnModuleByLearner(MA.User_Id, MA.Module_Id), 0)
            WHEN M.Module_Type = @moocModuleType AND Cumulative_Time_Spent > 0
                THEN Cumulative_Time_Spent
            WHEN M.Module_Type = @moocModuleType AND Module_Est_Time > 0 AND Completion_Percentage > 0
                THEN CAST((Module_Est_Time * Completion_Percentage) / 100 AS INT)
            ELSE NULL
        END
    ) / COUNT(MA.User_Id) AS averageTimeSpent,
    100 * CAST(SUM(CASE WHEN MA.Is_Complete = 1 THEN 1 ELSE 0 END) AS DECIMAL(18, 2)) / COUNT(MA.Module_ID) AS completionPercentage
FROM
    Module_Audiences MA
INNER JOIN 
    Modules M ON M.Module_ID = MA.Module_ID
OUTER APPLY (
    SELECT TOP 1 *
    FROM Module_Audience_Metadata mam
    WHERE mam.Module_ID = MA.Module_ID
      AND mam.User_Id = MA.User_Id
) mam
WHERE
    M.Skill_ID = @skillId
GROUP BY
    M.Module_Type

UNION ALL

SELECT 
    @artifactType AS moduleType,
    CAST(SUM(Total_Time_Spent) AS DECIMAL(18, 2))/60 AS averageTimeSpent,
    CAST(AVG(Percentage_Completion) AS DECIMAL(18, 2)) AS completionPercentage
FROM Artifact_Audiences AS aa
INNER JOIN Artifacts AS a ON a.Artifact_ID = aa.Artifact_ID
WHERE  Associated_Disprz_Skills  LIKE 
      '%' + CAST((SELECT Disprz_Skill_Id FROM Skills WHERE Skill_ID = @skillId) AS VARCHAR) + '%'