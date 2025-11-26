SELECT Disprz_Skill_Id 
FROM Skills 
WHERE Disprz_Skill_Id IS NOT NULL 
AND Skill_ID = @skillId;
