DECLARE @viewId INT, @isViewed BIT = 1;

-- Check if the user has already viewed the BuzzPost and if the user is not the author
IF NOT EXISTS (
    SELECT 1 
    FROM [BuzzPost_Views] 
    WHERE User_Id = @userId AND BuzzPost_Id = @buzzPostId
) AND @isNotAuthor = 1
BEGIN
    -- Set isViewed to 0 and update the view count for the BuzzPost
    SET @isViewed = 0;
    UPDATE [BuzzPosts] 
    SET View_Count = View_Count + 1 
    WHERE BuzzPost_Id = @buzzPostId;
END

-- Insert a new view record into the BuzzPost_Views table
INSERT INTO [BuzzPost_Views] (BuzzPost_Id, User_Id, Viewed_On, Updated_On, Session_Identifier)
VALUES (@buzzPostId, @userId, GETUTCDATE(), GETUTCDATE(), @sessionIdentifier);

-- Get the identity of the inserted row
SET @viewId = SCOPE_IDENTITY();

-- Select the view ID and whether it was viewed previously
SELECT @viewId AS buzzPostViewId, @isViewed AS isViewedPreviously;
