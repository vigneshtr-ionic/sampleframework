WITH user_ids AS (
    SELECT unnest(string_to_array(@userIds, ','))::INT AS user_id
)
UPDATE Users u
SET Updated_On = @updatedOn,
    User_Status = @userStatus
FROM user_ids
WHERE u.User_Id = user_ids.user_id;