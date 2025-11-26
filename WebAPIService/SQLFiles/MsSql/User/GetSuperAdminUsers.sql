DECLARE @admin NVARCHAR(5) = '3';
DECLARE @skillMaster INT = 1;

CREATE TABLE #tblUserIds ( userId INT );
INSERT INTO #tblUserIds
SELECT value FROM openjson(@userIdsJson);

SELECT skm.User_Id 
FROM Skill_Users_Mapping skm
JOIN #tblUserIds ON skm.User_Id = #tblUserIds.userId
JOIN Users u ON skm.User_Id = u.User_Id AND User_Contexts LIKE '%'+@admin+'%'
LEFT JOIN Admin_User_Data_Access_Restrictions ar ON u.User_Id = ar.Admin_User_Id
WHERE ar.Admin_User_Id IS NULL 
AND skm.User_Context_Id = @skillMaster
AND skm.Skill_ID = @skillId;