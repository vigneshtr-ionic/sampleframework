
CREATE TABLE #tblSkillIds
(
	skillId INT
);
  
INSERT INTO #tblSkillIds 
	SELECT CAST(value AS INT) FROM string_split(@skillIds,',')

SELECT Skill_Id, User_Id, User_Context_Id ,Is_Skill_Driven_Enrolment from Skill_Users_Mapping
JOIN #tblSkillIds ON Skill_Users_Mapping.Skill_Id = #tblSkillIds.skillId
WHERE User_Id = @userId and User_Context_Id = @userContextId;
