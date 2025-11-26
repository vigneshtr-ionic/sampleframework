DECLARE @draftState INT = 1;
DECLARE @classroomModule INT = 4;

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
    OUTER APPLY
    (
        SELECT 
            IIF(cmu.batchStatus = @draftState, 0, 1) AS batchCount
    ) bs
WHERE
    cmu.User_Id = @userId
    AND m.Module_Type = @classroomModule
GROUP BY
    ma.Module_Id;