SELECT
    M.Module_Type AS moduleType,
    SUM(
        CASE
            WHEN M.Module_Type = @selfpacedModuleType AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time)
                THEN (2 * Module_Est_Time)
            WHEN M.Module_Type IN (@selfpacedModuleType, @liveModuleType)
                THEN NULLIF(Cumulative_Time_Spent, 0)
            WHEN M.Module_Type = @classroomModuleType AND Audience_Metadata IS JSON AND Is_Complete = true
                THEN NULLIF(get_time_spent_on_module_by_learner(MA.User_Id, MA.Module_ID), 0)
            WHEN M.Module_Type = @moocModuleType AND Cumulative_Time_Spent > 0
                THEN Cumulative_Time_Spent
            WHEN M.Module_Type = @moocModuleType AND Module_Est_Time > 0 AND Completion_Percentage > 0
                THEN CAST((Module_Est_Time * Completion_Percentage) / 100 AS INT)
            ELSE NULL
        END
    ) / COUNT(MA.User_Id) AS averageTimeSpent,
    100 * CAST(SUM(CASE WHEN MA.Is_Complete = true THEN 1 ELSE 0 END) AS DECIMAL(18, 2)) / COUNT(MA.Module_ID) AS completionPercentage
FROM
    Module_Audiences MA
INNER JOIN
    Modules M ON M.Module_ID = MA.Module_ID
WHERE
    M.Skill_ID = @skillId
GROUP BY
    M.Module_Type;