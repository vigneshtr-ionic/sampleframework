Update User_Preference
Set User_Preference = JSON_MODIFY(User_Preference,'$.autoAssignToNewSkills','true')
Where ISJSON(User_Preference) > 0 AND JSON_VALUE(User_Preference,'$.autoAssignToNewSkills') is NULL
GO