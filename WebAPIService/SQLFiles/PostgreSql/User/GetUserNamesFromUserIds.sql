WITH tblUserIds AS (
    SELECT value AS userId FROM string_split(@userIds, ',')
)
SELECT DISTINCT 
    u.User_Name AS UserName
FROM 
    Users u
INNER JOIN 
    tblUserIds t ON u.User_Id = t.userId;