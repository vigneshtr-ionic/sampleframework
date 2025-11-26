WITH tblUserIds AS (
    SELECT value::INT AS User_Id
    FROM jsonb_array_elements_text(@jsonInput::jsonb)
)

INSERT INTO BuzzPost_Audience (BuzzPost_Id, User_Id, Updated_On)
SELECT
    @buzzPostId AS BuzzPost_Id,
    tblUserIds.User_Id AS User_Id,
    CURRENT_TIMESTAMP AT TIME ZONE 'UTC' AS Updated_On
FROM
    tblUserIds
    LEFT JOIN BuzzPost_Audience ON @buzzPostId = BuzzPost_Audience.BuzzPost_Id
    AND tblUserIds.User_Id = BuzzPost_Audience.User_Id
WHERE
    BuzzPost_Audience.User_Id IS NULL;