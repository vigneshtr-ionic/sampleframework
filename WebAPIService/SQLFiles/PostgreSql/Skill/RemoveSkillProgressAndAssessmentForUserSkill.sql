DELETE FROM User_Skill_Progress
WHERE User_ID = @userId 
AND Skill_Id = @skillId;

DELETE FROM Skill_User_Assessments 
WHERE User_ID = @userId 
AND Skill_Id = @skillId;