/*
DROP TABLE IF EXISTS #programCategoryExistRecs
DROP TABLE IF EXISTS #programCategoryRecs

CREATE TABLE #programCategoryExistRecs
(
	existingProgramCategoryId INT
)

CREATE TABLE #programCategoryRecs
(
	programCategoryId INT
)

-- Getting Prgoram Category Ids in LXP Skill Categories --
INSERT INTO #programCategoryRecs
Select value as programCategoryId from  Application_Settings
CROSS APPLY OPENJSON(Setting_Value ,'$.skillCategoryIds')
where Setting_Id = 47

INSERT INTO #programCategoryExistRecs
Select programCategoryId From #programCategoryRecs
EXCEPT
Select Distinct Program_Category_Id From Programs Where Program_Category_Id != 0

IF (Select Count(existingProgramCategoryId) From #programCategoryExistRecs) > 0
BEGIN
	PRINT 'Added skillCategoryIds in Application_Settings is not available in Program Category, Please check and update';
END
ELSE 
	DROP TABLE IF EXISTS #programContainingSkillRecs

	CREATE TABLE #programContainingSkillRecs
	(
		programId INT
	)

	-- Getting Program which containing only Skills or Mapped to Competency_Level --
	INSERT INTO #programContainingSkillRecs
	Select Distinct S.Program_Id as programId FROM SKILLS S
	where S.disprz_skill_Id > 0
	Group By S.Program_Id
	Having Count(S.Skill_Id) = (Select Count(SK.Skill_Id) from Skills SK Where SK.Program_Id = S.Program_Id)
	Union
	Select Distinct S.Program_Id as programId FROM SKILLS S
	Join Competency_Levels CL on S.Skill_Id = CL.Associated_skill_id 
	where CL.Associated_skill_id > 0 And S.disprz_skill_Id is null
	Group By S.Program_Id
	Having Count(Distinct CL.Associated_skill_id) = (Select Count(SK.Skill_Id) from Skills SK Where SK.Program_Id = S.Program_Id And SK.disprz_skill_Id is null)
	Union
	Select Distinct P.Program_Id as programId FROM Programs P
	Inner Join #programCategoryRecs PC on P.Program_Category_Id = PC.programCategoryId
	where P.Program_Skills_Count = 0

	Update P
	SET Program_Type = 2
	From Programs P
	Inner Join #programCategoryRecs PC on P.Program_Category_Id = PC.programCategoryId
	Inner Join #programContainingSkillRecs PCS on P.Program_Id = PCS.programId 
	WHERE Program_Type = 1 AND (select count(1) from skills where program_Id = program_id) > 0
GO
*/