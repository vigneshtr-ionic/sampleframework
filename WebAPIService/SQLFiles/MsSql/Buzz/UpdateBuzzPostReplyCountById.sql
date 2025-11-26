UPDATE BuzzPosts
SET Reply_Count = (
    SELECT COUNT(comment_id)
    FROM BuzzPost_Comments
    WHERE Reply_to_comment_id = 0 AND buzzPost_id = @buzzPostId
)
WHERE BuzzPost_Id = @buzzPostId;
