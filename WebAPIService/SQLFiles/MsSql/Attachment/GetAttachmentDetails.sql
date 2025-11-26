IF @isSkyDive = 1
BEGIN
    SELECT 
        Attachment_Id AS downloadContextId, 
        Orginal_File_Url AS originalFileUrl
    FROM OJT_File_Attachment_histories
    WHERE Attachment_Id = @attachmentId;
END
ELSE
BEGIN
    SELECT 
        Attachment_Id AS downloadContextId, 
        Orginal_File_Url AS originalFileUrl
    FROM File_Attachments
    WHERE Attachment_Id = @attachmentId;
END