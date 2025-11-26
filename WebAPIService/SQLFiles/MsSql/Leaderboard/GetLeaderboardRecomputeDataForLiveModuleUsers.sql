DECLARE @liveModule INT = 2;
SELECT
    MA.User_Id AS userId,
    MA.Module_ID AS moduleId,
    CASE
        WHEN CONVERT(
            decimal,
            JSON_VALUE(MA.Audience_Metadata, '$.sessionDuration')
        ) > 0 THEN (
            (
                CONVERT(
                    decimal,
                    JSON_VALUE(MA.Audience_Metadata, '$.sessionAttendedDuration')
                ) + CONVERT(
                    decimal,
                    ISNULL(
                        JSON_VALUE(MA.Audience_Metadata, '$.replayAttendedDuration'),
                        0
                    )
                )
            ) / CONVERT(
                decimal,
                JSON_VALUE(MA.Audience_Metadata, '$.sessionDuration')
            )
        ) * 100
        ELSE MA.Completion_Percentage
    END AS completionPercentage
FROM
    Module_Audiences MA
    INNER JOIN Modules M ON M.Module_ID = MA.Module_ID
    AND M.Module_Type = @liveModule
    AND MA.Completion_Percentage > @newPercent
    AND MA.Audience_Metadata <> ''
    AND ISJSON(MA.Audience_Metadata) > 0