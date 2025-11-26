CREATE TABLE #tblUserIds ( userId INT ); 
INSERT INTO #tblUserIds 
SELECT VALUE FROM 
OPENJSON(@learnerIds,'$') 
SELECT User_Id AS userId,
ISNULL(User_Preferred_Language,'en') AS userPrefLang FROM Users
JOIN #tblUserIds ON Users.User_Id = #tblUserIds.userId