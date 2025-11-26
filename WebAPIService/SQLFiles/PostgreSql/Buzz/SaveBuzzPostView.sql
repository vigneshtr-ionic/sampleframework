WITH user_view AS (
    SELECT EXISTS (
        SELECT 1 
        FROM BuzzPost_Views 
        WHERE User_Id = @userId AND BuzzPost_Id = @buzzPostId
    ) AS user_exists
),
update_view_count AS (
    UPDATE BuzzPosts 
    SET View_Count = View_Count + 1 
    WHERE BuzzPost_Id = @buzzPostId
    AND (SELECT user_exists FROM user_view) = FALSE
    AND @isNotAuthor = TRUE
    RETURNING View_Count
),
insert_view AS (
    INSERT INTO BuzzPost_Views (BuzzPost_Id, User_Id, Viewed_On, Updated_On, Session_Identifier)
    VALUES (@buzzPostId, @userId, CURRENT_TIMESTAMP AT TIME ZONE 'UTC', CURRENT_TIMESTAMP AT TIME ZONE 'UTC', @sessionIdentifier)
    RETURNING View_Id
),
view_status AS (
    SELECT
        (SELECT View_Id FROM insert_view) AS buzzPostViewId,
        (CASE 
            WHEN (SELECT user_exists FROM user_view) = FALSE AND @isNotAuthor = TRUE 
            THEN FALSE 
            ELSE TRUE 
         END) AS isViewedPreviously
)

SELECT buzzPostViewId, isViewedPreviously
FROM view_status;