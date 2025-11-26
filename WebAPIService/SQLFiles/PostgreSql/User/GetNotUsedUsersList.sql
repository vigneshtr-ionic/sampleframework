CREATE TEMP TABLE tbl_input_parameters 
AS SELECT 
@userIds as userIds;

DO $$
DECLARE
    userIds TEXT := 
	(
		SELECT 
		userIds 
		FROM 
		tbl_input_parameters
	);
    userStatusActive INT := 1;
BEGIN
    CREATE TEMP TABLE temp_users (
        User_Id INT
    );

    IF userIds IS NULL OR userIds = '' THEN
        -- Case when userIds is null or empty
        INSERT INTO temp_users
        SELECT U.User_Id 
        FROM Users U
        LEFT JOIN User_Sessions US ON US.User_Id = U.User_Id
        WHERE US.User_Id IS NULL 
        AND U.Email IS NOT NULL 
        AND U.Email <> '' 
        AND U.User_Status = userStatusActive;
    ELSE
        -- Case when userIds is not null or empty
        WITH tblUserIds AS (
            SELECT unnest(string_to_array(userIds, ','))::INT AS userId
        )

        INSERT INTO temp_users
        SELECT U.User_Id 
        FROM Users U
        INNER JOIN tblUserIds ON tblUserIds.userId = U.User_Id
        LEFT JOIN User_Sessions US ON US.User_Id = U.User_Id
        WHERE US.User_Id IS NULL 
        AND U.Email IS NOT NULL 
        AND U.Email <> '' 
        AND U.User_Status = userStatusActive;
    END IF;
END $$;

SELECT * FROM temp_users;
