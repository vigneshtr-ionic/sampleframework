WITH tblVariables AS (
    SELECT 
        1 AS draftState, 
        4 AS classroomModule
)
SELECT
    MAX(bs.batchCount) AS hasPublishedBatch,
    ma.Module_Id AS moduleId
FROM
    Module_Audiences ma
    JOIN Classroom_Module_Users cmu 
        ON ma.User_Id = cmu.User_Id 
        AND ma.Module_Id = cmu.Module_Id
    JOIN Modules m 
        ON m.Module_id = ma.Module_Id
    JOIN tblVariables 
		ON 1=1
    LEFT JOIN LATERAL (
        SELECT 
            CASE 
                WHEN cmu.batchStatus = tblVariables.draftState THEN 0 
                ELSE 1 
            END AS batchCount
    ) bs ON true
WHERE
    cmu.User_Id = @userId
    AND m.Module_Type = tblVariables.classroomModule
GROUP BY
    ma.Module_Id;