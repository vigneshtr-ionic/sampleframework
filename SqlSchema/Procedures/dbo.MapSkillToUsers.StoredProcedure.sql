CREATE OR ALTER PROCEDURE [dbo].[MapSkillToUsers]  
 @userIds NVARCHAR(max),  
 @skillId NVARCHAR(max),  
 @userContext INT,  
 @userRoleName nvarchar(200),  
 @isSelfEnrolled BIT,  
 @competencyLevel INT,
 @metaData NVARCHAR(MAX) = NULL,
 @usersToTargetProficiencyLevelMap NVARCHAR(max) = NULL,
 @isSkillDrivenEnrolment BIT = 0
AS  
BEGIN   
  DECLARE @isLxpEssentialsClient BIT = 
  (
      SELECT CASE WHEN EXISTS (
          SELECT 1
          FROM Application_Settings
          CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
          WHERE Setting_Id = 42 AND value = 'lxp'
      ) THEN 1 ELSE 0 END
  );

  DECLARE @ProgramType INT = 
  (
      SELECT TOP 1 Programs.Program_Type 
      FROM Skills
      JOIN Programs ON Skills.Program_Id = Programs.Program_Id
      WHERE Skills.Skill_ID = @skillId
  );
  
  CREATE TABLE #tblUserIds
  (
	User_Id INT
  );
  
  INSERT INTO #tblUserIds 
	SELECT DISTINCT CAST(value AS INT) FROM string_split(@userIds,',')
  
  CREATE TABLE #tblUserIdsToInsert
  (
	User_Id INT,
  Target_Proficiency_Level INT
  );

  IF (@isSkillDrivenEnrolment = 1 AND @userContext = 2 AND @isLxpEssentialsClient = 1 AND @ProgramType = 2)
  BEGIN
      UPDATE sm
      SET 
          sm.Is_Skill_Driven_Enrolment = 1,
          sm.Skill_User_Role_Name      = ISNULL(@userRoleName, sm.Skill_User_Role_Name),
          sm.Updated_On                = GETUTCDATE()
      FROM Skill_Users_Mapping sm
      INNER JOIN #tblUserIds u ON sm.User_Id = u.User_Id
      WHERE sm.Skill_ID = @skillId
        AND sm.User_Context_Id = 2
        AND sm.Is_Skill_Driven_Enrolment = 0;
  END

  INSERT INTO #tblUserIdsToInsert
	SELECT #tblUserIds.User_Id, UTTP.[value] from #tblUserIds
	LEFT JOIN Skill_Users_Mapping on #tblUserIds.User_Id = Skill_Users_Mapping.User_Id AND Skill_Users_Mapping.Skill_ID = @skillId AND Skill_Users_Mapping.User_Context_Id = @userContext
  LEFT JOIN OPENJSON(ISNULL(@usersToTargetProficiencyLevelMap, '{}')) UTTP ON UTTP.[Key] = #tblUserIds.User_Id
	WHERE Skill_Users_Mapping.User_Id IS NULL


  INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level,Meta_Data, Target_Proficiency_Level,Is_Skill_Driven_Enrolment)
    Select @skillId,User_Id,@userContext,@isSelfEnrolled,GETUTCDATE(),@userRoleName,@competencyLevel,@metaData,Target_Proficiency_Level,
           CASE 
               WHEN @isSkillDrivenEnrolment = 1 
                AND @isLxpEssentialsClient = 1 
                AND @ProgramType = 2 
                AND @userContext = 2 
               THEN 1 
               ELSE 0 
           END
    FROM #tblUserIdsToInsert
  IF(@userContext = 2) -- 2 - Learner
  BEGIN
		UPDATE Skills set Skill_Learners_Count = (Skill_Learners_Count + (Select count(*) from #tblUserIdsToInsert)),Updated_On = GETUTCDATE() WHERE Skill_ID = @skillId
  END

  Select User_Id from #tblUserIdsToInsert
END  

GO
