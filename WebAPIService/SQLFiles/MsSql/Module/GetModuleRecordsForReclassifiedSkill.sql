select Content_Id from Reclassified_Skill_User_Content_Mapping
where Content_Type = 'module'
and Skill_Id = @skillId 
and User_Id = @userID