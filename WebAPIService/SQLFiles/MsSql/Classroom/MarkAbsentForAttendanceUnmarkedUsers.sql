UPDATE
    Module_Audiences
SET
    Participation_Log = JSON_MODIFY(Participation_Log, '$.attendance', 1)
WHERE
    Module_id = @moduleId
    AND (
        Participation_Log <> ''
        AND JSON_VALUE(ISNULL(Participation_Log, '{}'), '$.attendance') = 2
    )