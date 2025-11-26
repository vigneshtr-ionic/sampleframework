DROP TABLE IF EXISTS #tblUserIds;

DECLARE @userStatusActive INT = 1;

IF @userIds IS NULL OR @userIds = ''
BEGIN
    SELECT U.User_Id 
    FROM Users U
    LEFT JOIN User_Sessions US ON US.User_Id = U.User_Id
    WHERE US.User_Id IS NULL 
    AND U.Email IS NOT NULL 
    AND U.Email <> '' 
    AND U.User_Status = 1;
END
ELSE
BEGIN
    CREATE TABLE #tblUserIds (
        userId INT
    );
    
    INSERT INTO #tblUserIds 
    SELECT value 
    FROM string_split(@userIds, ',');

    SELECT U.User_Id 
    FROM Users U
    INNER JOIN #tblUserIds tu ON tu.userId = U.User_Id
    LEFT JOIN User_Sessions US ON US.User_Id = U.User_Id
    WHERE US.User_Id IS NULL 
    AND U.Email IS NOT NULL 
    AND U.Email <> '' 
    AND U.User_Status = @userStatusActive;
END