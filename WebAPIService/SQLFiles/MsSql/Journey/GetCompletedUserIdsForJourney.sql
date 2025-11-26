DROP TABLE IF EXISTS #tblUserIds;

CREATE TABLE #tblUserIds (
   userId INT
);
    
INSERT INTO #tblUserIds
SELECT value FROM string_split(@userIds, ',');
    
SELECT User_Id 
FROM Journey_User_Summary jus
INNER JOIN #tblUserIds tu ON jus.User_Id = tu.userId
WHERE Journey_Id = @journeyId AND Is_Complete = 1