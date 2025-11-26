ALTER PROCEDURE [dbo].[MapSkillsToUsers]  
 @userIds NVARCHAR(max),  
 @skillIds NVARCHAR(max),  
 @userContext INT,  
 @userRoleName nvarchar(20),  
 @isSelfEnrolled BIT,  
 @competencyLevel INT  
AS  
BEGIN  
  
  DECLARE @userIdCount INT  
  DECLARE @skillIdCount INT  
  DECLARE @userLoopCounter INT = 1  
  DECLARE @skillLoopCounter INT = 1  
  DECLARE @userId INT  
  DECLARE @skillId INT  
  DECLARE @SkillAssignmentCount INT = 0  
  
  DECLARE @tblUserIds TABLE (Id INT identity(1,1),User_Id INT NOT NULL)  
  DECLARE @tblSkillIds TABLE (Id INT identity(1,1),Skill_Id INT NOT NULL)  
  
  INSERT INTO @tblUserIds SELECT cast(Item as INT) FROM  UTIL_SplitString(@userIds, ',')  
  INSERT INTO @tblSkillIds SELECT cast(Item as INT) FROM  UTIL_SplitString(@skillIds, ',')  
  
  SET @userIdCount = (select count(User_Id) from @tblUserIds)  
  SET @skillIdCount = (select count(Skill_Id) from @tblSkillIds)  
  
  WHILE(@userLoopCounter <= @userIdCount)  
  BEGIN  
   SET @userId =  (SELECT User_Id from @tblUserIds WHERE ID = @userLoopCounter)  
    WHILE(@skillLoopCounter <= @skillIdCount)  
    BEGIN  
     SET @skillId =  (SELECT Skill_Id from @tblSkillIds WHERE ID = @skillLoopCounter)  
  
     IF NOT EXISTS(SELECT USER_ID FROM Skill_Users_Mapping where User_Id = @userId and Skill_ID = @skillId and Skill_User_Role_Name = @userRoleName)  
     BEGIN  
      INSERT INTO Skill_Users_Mapping   
      (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level)   
      VALUES  
      (@skillId,@userId,@userContext,@isSelfEnrolled,GETUTCDATE(),@userRoleName,@competencyLevel)  
  
      SET @SkillAssignmentCount = @SkillAssignmentCount + 1  
     END  
     SET @skillLoopCounter = @skillLoopCounter + 1        
    END  
  
   SET @skillLoopCounter = 1        
   SET @userLoopCounter = @userLoopCounter + 1  
  END  
  
  SELECT @SkillAssignmentCount;  
  
END  