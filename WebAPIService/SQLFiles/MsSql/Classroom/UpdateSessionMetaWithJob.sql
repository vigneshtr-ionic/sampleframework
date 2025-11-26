UPDATE
    BS
SET
    Session_metadata = a.metadata
FROM
    Batch_Sessions BS
    JOIN OPENJSON(@metaUpdateJson) WITH (
        moduleId INT '$.moduleId',
        sessionId INT '$.sessionId',
        metadata NVARCHAR(MAX) '$.metadata'
    ) a ON BS.Module_Id = a.moduleId
    AND Bs.Module_SessionRecord_Id = a.sessionId