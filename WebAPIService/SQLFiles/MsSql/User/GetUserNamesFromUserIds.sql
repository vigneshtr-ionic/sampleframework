CREATE TABLE #tblUserIds
(
userId INT
);
INSERT INTO #tblUserIds 
SELECT value from string_split(@userIds, ',')

SELECT DISTINCT u.User_Name as UserName from Users u
INNER JOIN #tblUserIds
on u.User_Id = #tblUserIds.userId