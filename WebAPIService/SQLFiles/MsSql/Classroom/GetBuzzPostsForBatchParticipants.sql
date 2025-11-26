SELECT
    DISTINCT bpa.User_Id AS participantId,
    CAST(
        JSON_VALUE(bp.BuzzPost_MetaData, '$.batchId') AS INT
    ) AS batchId,
    bp.BuzzPost_Id AS buzzPostId
FROM
    BuzzPosts bp
    JOIN BuzzPost_Audience bpa ON bp.BuzzPost_Id = bpa.BuzzPost_Id
    JOIN OPENJSON(@participantIds) AS participantJson ON bpa.User_Id = participantJson.value
    JOIN OPENJSON(@batchIds) AS batchIdJson ON CAST(
        JSON_VALUE(bp.BuzzPost_MetaData, '$.batchId') AS INT
    ) = batchIdJson.value
WHERE
    bp.BuzzPost_Type = 1
    AND bp.BuzzPost_Share_Type = 6
    AND bp.BuzzPost_MetaData <> ''
    AND ISJSON(bp.BuzzPost_MetaData) > 0
    AND ISNULL(JSON_VALUE(bp.BuzzPost_MetaData, '$.batchId'), 0) > 0