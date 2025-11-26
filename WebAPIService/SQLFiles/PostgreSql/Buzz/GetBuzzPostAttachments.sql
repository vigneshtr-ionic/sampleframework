SELECT
    attachmentPages.Attachment_Id AS attachmentId,
    attachmentPages.Page_Url AS pageUrl
FROM
    BuzzPost_Attachment_Pages attachmentPages
WHERE
    BuzzPost_Id = @buzzPostId