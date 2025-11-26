SELECT
    COMMENT.View_Id AS viewId,
    postview.User_Id AS authorId,
    COMMENT.BuzzPost_Id AS buzzPostId,
    COMMENT.Comment_Id AS commentId,
    (
        SELECT json_agg(json_build_object(
            'attachmentId', Attachment_Id,
            'attachmentContextId', Attachment_Context_Id,
            'attachmentContextType', Attachment_Context_Type,
            'fileUrl', Orginal_File_Url,
            'fileExtension', File_Extn,
            'attachmentMetaData', Attachment_MetaData,
            'isDownloadable', Is_Downloadable
        ))
        FROM File_Attachments
        WHERE Attachment_Context_Id = COMMENT.Comment_Id
          AND Attachment_Context_Type = @contextType
    ) AS fileAttachmentsJson,
    COMMENT.Text_Comment AS textComment,
    COMMENT.Video_Comment AS videoComment,
    COMMENT.Audio_Comment AS audioComment,
    COMMENT.Updated_On AS updatedOn,
    COMMENT.Commented_On AS commentedOn,
    users.Display_Name AS commentedUserName,
    users.Profile_Pic AS commentedUserImage,
    users.User_Contexts AS commentedUserContext,
    COMMENT.Reply_Count AS replyCount
FROM
    BuzzPost_Comments COMMENT
    INNER JOIN BuzzPost_Views postview ON COMMENT.View_Id = postview.View_Id
    INNER JOIN Users users ON postview.User_Id = users.User_Id
WHERE
    COMMENT.BuzzPost_Id = @buzzPostId
    AND COMMENT.Reply_To_Comment_Id = 0
ORDER BY
    commentedOn DESC;