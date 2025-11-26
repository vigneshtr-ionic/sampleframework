UPDATE
    ma
SET
    ma.Average_Score = tbl.Score,
    ma.Pass_Percentage = tbl.PassPercentage,
    ma.Updated_On = GETUTCDATE()
FROM
    Module_Audiences ma
    JOIN (
        SELECT
            @moduleId AS moduleId,
            lac.User_Id AS userId,
            AVG(Activity_Score) AS Score,
            CASE
                WHEN COUNT(Activity_Result) > 0 THEN CAST(
                    COUNT(
                        CASE
                            WHEN Activity_Result = 'Pass' THEN 1
                            ELSE NULL
                        END
                    ) / CAST(COUNT(Activity_Result) AS decimal(18, 2)) * 100 AS INT
                )
                ELSE NULL
            END AS PassPercentage
        FROM
            Learner_Activity_Completion lac
            JOIN Module_Activities_Mapping mam ON lac.Activity_Id = mam.Activity_ID
        WHERE
            mam.Module_ID = @moduleId
        GROUP BY
            lac.User_Id,
            mam.Module_ID
    ) AS tbl ON tbl.moduleId = ma.Module_ID
    AND ma.User_Id = tbl.userId