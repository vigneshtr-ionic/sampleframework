

CREATE OR ALTER PROCEDURE [dbo].[MapSkillToUsers]  
 @userIds NVARCHAR(max),  
 @skillId NVARCHAR(max),  
 @userContext INT,  
 @userRoleName nvarchar(200),  
 @isSelfEnrolled BIT,  
 @competencyLevel INT,
 @metaData NVARCHAR(MAX) = NULL,
 @usersToTargetProficiencyLevelMap NVARCHAR(max) = NULL
AS  
BEGIN   
  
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

  INSERT INTO #tblUserIdsToInsert
	SELECT #tblUserIds.User_Id, UTTP.[value] from #tblUserIds
	LEFT JOIN Skill_Users_Mapping on #tblUserIds.User_Id = Skill_Users_Mapping.User_Id AND Skill_Users_Mapping.Skill_ID = @skillId AND Skill_Users_Mapping.User_Context_Id = @userContext
  LEFT JOIN OPENJSON(ISNULL(@usersToTargetProficiencyLevelMap, '{}')) UTTP ON UTTP.[Key] = #tblUserIds.User_Id
	WHERE Skill_Users_Mapping.User_Id IS NULL


  INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level,Meta_Data, Target_Proficiency_Level)
    Select @skillId,User_Id,@userContext,@isSelfEnrolled,GETUTCDATE(),@userRoleName,@competencyLevel,@metaData,Target_Proficiency_Level from #tblUserIdsToInsert
  IF(@userContext = 2) -- 2 - Learner
  BEGIN
		UPDATE Skills set Skill_Learners_Count = (Skill_Learners_Count + (Select count(*) from #tblUserIdsToInsert)),Updated_On = GETUTCDATE() WHERE Skill_ID = @skillId
  END

  Select User_Id from #tblUserIdsToInsert
END  

GO
---- End of Script 1
