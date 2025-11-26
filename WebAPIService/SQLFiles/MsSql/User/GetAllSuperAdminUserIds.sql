DECLARE @skillMaster NVARCHAR(5) = '1';
DECLARE @admin NVARCHAR(5) = '3';
DECLARE @active INT = 1;

SELECT Users.User_Id
FROM Users
INNER JOIN User_Preference ON Users.User_Id = User_Preference.User_Id
LEFT JOIN Admin_User_Data_Access_Restrictions ON Users.User_Id = Admin_User_Data_Access_Restrictions.Admin_User_Id
WHERE User_Contexts LIKE '%'+@admin+'%' 
    AND User_Contexts LIKE '%'+@skillMaster+'%' 
    AND Users.User_Id <> @userId
    AND User_Status = @active
    AND Admin_User_Data_Access_Restrictions.Admin_User_Id IS NULL 
    AND ISJSON(User_Preference.User_Preference) > 0 
    AND JSON_VALUE(User_Preference.User_Preference,'$.autoAssignToNewSkills') = 'true'