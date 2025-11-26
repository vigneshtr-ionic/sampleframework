-- Create a temporary table to store user IDs
CREATE TABLE #tblUserIds ( userId INT );

-- Insert user IDs into the temporary table by parsing a JSON array
INSERT INTO #tblUserIds
SELECT VALUE
FROM OPENJSON(@userIdsJson);

-- Select the journey ID and the count of users for each journey
SELECT 
    journey_Id AS journeyId, 
    COUNT(*) AS journeyUsersCount
FROM 
    Journey_Users
JOIN 
    #tblUserIds 
    ON #tblUserIds.userId = Journey_Users.user_Id
GROUP BY 
    journey_Id;
