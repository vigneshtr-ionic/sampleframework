WITH cteVariables AS (
	SELECT 2 AS liveModule
)
SELECT
    MA.User_Id AS userId,
    MA.Module_ID AS moduleId,
    CASE
        WHEN (MA.Audience_Metadata->>'sessionDuration')::decimal > 0 THEN (
            (
                (MA.Audience_Metadata->>'sessionAttendedDuration')::decimal +
                COALESCE((MA.Audience_Metadata->>'replayAttendedDuration')::decimal, 0)
            ) / (MA.Audience_Metadata->>'sessionDuration')::decimal
        ) * 100
        ELSE MA.Completion_Percentage
    END AS completionPercentage
FROM
    Module_Audiences MA
	JOIN cteVariables ON true
    JOIN Modules M ON M.Module_ID = MA.Module_ID
    AND M.Module_Type = cteVariables.liveModule
WHERE
    MA.Completion_Percentage > @newPercent
    AND MA.Audience_Metadata IS JSON;