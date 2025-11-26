WITH tblVariables AS (
	SELECT '1' AS skillMaster,
		   '3' AS admin,
			1 AS active
)
SELECT Users.User_Id
FROM Users
INNER JOIN tblVariables ON 1=1
INNER JOIN User_Preference ON Users.User_Id = User_Preference.User_Id
LEFT JOIN Admin_User_Data_Access_Restrictions ON Users.User_Id = Admin_User_Data_Access_Restrictions.Admin_User_Id
WHERE User_Contexts LIKE '%' || tblVariables.admin || '%' 
    AND User_Contexts LIKE '%' || tblVariables.skillMaster || '%'
    AND Users.User_Id <> @userId
    AND User_Status = tblVariables.active 
    AND Admin_User_Data_Access_Restrictions.Admin_User_Id IS NULL 
    AND User_Preference.User_Preference IS JSON
    AND (User_Preference.User_Preference::JSONB ->> 'autoAssignToNewSkills')::boolean = true;