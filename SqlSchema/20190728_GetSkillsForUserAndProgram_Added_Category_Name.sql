ALTER   PROCEDURE [dbo].[GetSkillsForUserAndProgram]  
	@userId INT,  
	@programId INT 
AS 
BEGIN

  SELECT 
	  Skills.Skill_ID as skillId,  
	  Skill_Name as name,  
	  Skill_Description as description,  
	  Skill_Image_URL as imageUrl,  
	  Skill_Learners_Count as learnersCount,  
	  Skill_Modules_Count as modulesCount,  
	  (case when Skill_Learners_Count > 0 then Skill_Learners_Count - 1 else 0 end) as peersCount,  
	  Skill_Masters_Count as skillMastersCount,  
	  Program_Name as programName,  
	  Program_Description as programDescription,  
	  Programs.Program_Id as programId,  
	  Program_Category_Id as programCategoryId,  
	  (
	  CASE
		WHEN Program_Category_Id > 0 AND EXISTS(SELECT Category_Name FROM Program_Categories WHERE Category_Id = Program_Category_Id)
		THEN (SELECT Category_Name FROM Program_Categories WHERE Category_Id = Program_Category_Id)
		ELSE NULL
	  END
	  ) as programCategoryName,  
	  Current_Competency_Level as competencyLevel,  
	  cast(1 as bit) as isAccessible,  
	  Is_User_Self_Enrolled as isSelfEnrolled  
  from Skill_Users_Mapping  
  inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id  
  inner join Programs on Skills.Program_Id = Programs.Program_Id  
  where User_Id = @userId 
  and User_Context_Id = 2 
  and Programs.Program_Id = ISNULL(@programId,Programs.Program_Id) 
	
END  

GO