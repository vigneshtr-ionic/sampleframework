WITH tblBatchIds AS (
    SELECT
        value AS batchId
    FROM
        string_split(@batchIds, ',')
),
variables AS (
    SELECT 7 AS batchAttachment
)
SELECT
    f.Attachment_Context_Type AS attachmentContextType,
    f.Attachment_Context_Id AS attachmentContextId,
    f.Attachment_Id AS attachmentId,
    f.Orginal_File_Url AS fileUrl,
    f.File_Extn AS fileExtension,
    f.Attachment_MetaData AS attachmentMetaData,
    f.Is_Downloadable AS isDownloadable,
    f.Updated_On AS updatedOn,
    f.Uploaded_By AS uploadedBy
FROM
    File_Attachments f
    INNER JOIN tblBatchIds tbi ON tbi.batchId = f.Attachment_Context_Id
WHERE
    f.Attachment_Context_Type = (SELECT batchAttachment FROM variables)