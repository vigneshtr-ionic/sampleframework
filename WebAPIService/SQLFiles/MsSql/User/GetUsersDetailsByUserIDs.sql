-- Drop the temporary table if it exists
DROP TABLE IF EXISTS #tempUserIdTbl;

-- Create a temporary table to hold user IDs
CREATE TABLE #tempUserIdTbl (userId INT);

-- Insert user IDs into the temporary table from a JSON array
INSERT INTO #tempUserIdTbl
SELECT VALUE 
FROM OPENJSON(@userIds, '$');

-- Select user details from the Users table based on the user IDs in the temporary table
SELECT 
    u.User_Id AS UserId,
    u.Email AS Email,
    u.First_Name AS FirstName,
    u.Last_Name AS LastName,
    u.User_Name AS UserName,
    ISNULL(User_Preferred_Language, 'en') AS userPreferredLanguage
FROM Users u
JOIN #tempUserIdTbl ON #tempUserIdTbl.userId = u.User_Id;
