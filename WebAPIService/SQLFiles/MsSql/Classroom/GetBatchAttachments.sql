DROP TABLE IF EXISTS #tblBatchIds
DECLARE @batchAttachment INT = 7;
CREATE TABLE #tblBatchIds(
batchId INT
);

INSERT INTO
    #tblBatchIds(batchId)
SELECT
    VALUE
FROM
    STRING_SPLIT(@batchIds, ',')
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
    INNER JOIN #tblBatchIds tbi ON tbi.batchId = f.Attachment_Context_Id
WHERE
    f.Attachment_Context_Type = @batchAttachment