DELETE FROM BuzzPost_Audience
WHERE BuzzPost_Id = @buzzPostId;

DELETE FROM BuzzPost_Batches
WHERE BuzzPost_Id = @buzzPostId;

DELETE FROM BuzzPost_Comments
WHERE BuzzPost_Id = @buzzPostId;

DELETE FROM BuzzPost_Views
WHERE BuzzPost_Id = @buzzPostId;

DELETE FROM BuzzPost_Attachment_Pages
WHERE BuzzPost_Id = @buzzPostId;

DELETE FROM BuzzPost_Attachments
WHERE BuzzPost_Id = @buzzPostId;

DELETE FROM BuzzPosts
WHERE BuzzPost_Id = @buzzPostId;