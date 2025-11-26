/****** Object:  StoredProcedure [dbo].[AssessModuleAccessibilityForLearners]    Script Date: 15/11/19 3:09:43 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[AssessModuleAccessibilityForLearners]  
@moduleIds NVARCHAR(max),
@userId int
AS
BEGIN

	--IF OBJECT_ID('tempdb..#tblModuleIds') IS NOT NULL
	--    DROP TABLE #tblModuleIds

	CREATE TABLE #tblModuleIds (Module_Id INT NOT NULL)

	INSERT INTO #tblModuleIds SELECT cast(Item as INT) FROM  UTIL_SplitString(@moduleIds, ',')

	select Module_ID as moduleId from Modules where Module_Id in ( select Module_Id from #tblModuleIds ) 
	AND Allow_Self_Enrollment = 1   
 AND (  
  Strictly_Enforce_Discoverability_Targets = 0 OR   
  (Module_Metadata IS NULL OR LEN(Module_Metadata) = 0) OR  
  (JSON_VALUE(Module_Metadata, '$.targetAudienceFor') NOT IN (1,3)) OR  -- SELF_ONLY = 1, PUSH_ONLY = 2, BOTH = 3 
  (  
   -- Means UDF criteria should be checked
   (select COUNT(Distinct Field_Id)   
   from Module_User_Defined_Field_Associations   
   where Module_Id = Modules.Module_Id) =   
   ( select COUNT(Distinct Module_User_Defined_Field_Associations.Field_Id)   
   from Module_User_Defined_Field_Associations   
   inner join User_Meta_Data on Module_User_Defined_Field_Associations.Field_Id = User_Meta_Data.Field_Id   
   and cast(Module_User_Defined_Field_Associations.List_Item_Id as varchar(300)) = User_Meta_Data.Field_Value   
   where User_Id = @userId and Module_Id = Modules.Module_Id)  
  )
 )
END

GO


ALTER PROCEDURE [dbo].[GetSkillsForUserAndProgram]    
 @userId INT,    
 @programId INT   
AS   
BEGIN  
  

  DECLARE @UnenrolledModuleIds NVARCHAR(MAX) = '';
  SELECT     @UnenrolledModuleIds = STRING_AGG(CAST(Modules.Module_Id AS NVARCHAR(MAX)), ',') FROM Modules
  INNER JOIN Skills on Modules.Skill_ID = Skills.Skill_ID
  INNER JOIN Programs on Programs.Program_Id = Skills.Program_Id
  WHERE      Programs.Program_Id = ISNULL(@programId,Programs.Program_Id)
  AND        Modules.Module_Id NOT IN (SELECT Module_ID FROM Module_Audiences WHERE User_Id = @userId);

  CREATE TABLE #tblExplorableModuleIds (Skill_Id INT NULL DEFAULT 0, Module_Id INT NOT NULL);
  IF LEN(@UnenrolledModuleIds) > 0
  BEGIN
	INSERT INTO #tblExplorableModuleIds (Module_Id)
	EXEC [AssessModuleAccessibilityForLearners] @UnenrolledModuleIds, @userId;

	UPDATE #tblExplorableModuleIds
	SET    #tblExplorableModuleIds.Skill_Id = Modules.Skill_ID
	FROM   #tblExplorableModuleIds
	INNER JOIN Modules ON #tblExplorableModuleIds.Module_Id = Modules.Module_ID;
  END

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
   Is_User_Self_Enrolled as isSelfEnrolled,
   (SELECT COUNT(Module_Id) FROM #tblExplorableModuleIds Where Skill_Id = Skill_Users_Mapping.Skill_Id) as explorableModulesCount  
  from Skill_Users_Mapping    
  inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id    
  inner join Programs on Skills.Program_Id = Programs.Program_Id    
  where User_Id = @userId   
  and User_Context_Id = 2   
  and Programs.Program_Id = ISNULL(@programId,Programs.Program_Id)   
   
END    
  
GO

