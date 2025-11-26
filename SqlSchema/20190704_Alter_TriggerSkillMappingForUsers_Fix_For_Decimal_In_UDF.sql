  
----------  
  
ALTER  PROCEDURE [dbo].[TriggerSkillMappingForUsers]    
 @mappingID INT    
AS    
    
BEGIN    
    
--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL    
--    DROP TABLE #tblUserIds    
    
--IF OBJECT_ID('tempdb..#tblSkillIds') IS NOT NULL    
--    DROP TABLE #tblSkillIds    
    
--IF OBJECT_ID('tempdb..#tblUserIdsNotInSkillMapping') IS NOT NULL    
--    DROP TABLE #tblUserIdsNotInSkillMapping    
    
CREATE TABLE #tblUserIds    
(    
 Id INT IDENTITY(1,1),    
 User_Id INT NOT NULL    
)    
    
CREATE TABLE #tblSkillIds    
(    
 Id INT IDENTITY(1,1),    
 Skill_Id INT NOT NULL    
)    
    
CREATE TABLE #tblUserIdsNotInSkillMapping    
(    
 User_Id INT NOT NULL    
)    
  
CREATE TABLE #tblSkillUsersNewlyMapped    
(    
 Skill_Id INT NOT NULL,  
 User_Id INT NOT NULL  
)    
    
DECLARE @SkillAssignmentCount INT = 0     
DECLARE @assignCompulsoryModule BIT    
    
BEGIN TRY    
 BEGIN TRANSACTION    
    
  DECLARE @fieldIdCount INT    
  DECLARE @userIdCount INT    
  DECLARE @skillIdCount INT    
  DECLARE @userLoopCounter INT = 1    
  DECLARE @skillLoopCounter INT = 1    
  DECLARE @userId INT    
  DECLARE @skillId INT    
    
    
  DECLARE @userContext INT    
  DECLARE @userRoleName NVARCHAR(20)    
  SET @userContext = 2    
  SET @userRoleName = (SELECT DISTINCT TOP 1 User_Role_Name FROM User_Roles WHERE User_Role_Context_Id = 2)    
    
    
  SET @fieldIdCount = (SELECT count(DISTINCT Field_Id) from UDFS_Mapping_Field_Value_Associations where Mapping_Id=@mappingID)    
    
  INSERT INTO #tblUserIds     
  SELECT User_Id from User_Meta_Data INNER JOIN UDFS_Mapping_Field_Value_Associations    
  ON User_Meta_Data.Field_Id = UDFS_Mapping_Field_Value_Associations.Field_Id AND User_Meta_Data.Field_Value = CAST (UDFS_Mapping_Field_Value_Associations.List_Item_Id AS NVARCHAR(20))  
   WHERE Mapping_Id=@mappingID AND ISNUMERIC(TRY_PARSE(Field_Value AS INT)) = 1     
   GROUP BY User_Id HAVING count(DISTINCT UDFS_Mapping_Field_Value_Associations.field_Id) = @fieldIdCount    
    
  INSERT INTO #tblSkillIds select DISTINCT Skill_Id from UDFS_Mapping_Skill_Associations where Mapping_Id = @mappingID     
    
  SET @userIdCount = (select count(User_Id) from #tblUserIds)    
  SET @skillIdCount = (select count(Skill_Id) from #tblSkillIds)    
    
  IF @userIdCount > 0 AND @skillIdCount > 0 AND ISNULL(@userRoleName,'') != ''    
  BEGIN    
   WHILE(@skillLoopCounter <= @skillIdCount)      
   BEGIN      
    SET @skillId =  (SELECT Skill_Id FROM #tblSkillIds WHERE ID = @skillLoopCounter)     
    INSERT INTO #tblUserIdsNotInSkillMapping SELECT User_Id FROM #tblUserIds WHERE User_Id NOT IN     
    (    
     SELECT User_Id FROM Skill_Users_Mapping WHERE Skill_ID = @skillId and Skill_User_Role_Name = @userRoleName   
    )    
    
    INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level)       
    SELECT @skillId,User_Id,@userContext,0,GETUTCDATE(),@userRoleName,0 FROM #tblUserIdsNotInSkillMapping    
    
    SET @SkillAssignmentCount = @SkillAssignmentCount + (SELECT COUNT(1) FROM #tblUserIdsNotInSkillMapping)    
  
 -- Keep adding the newly mapped users into each skill into #tblSkillUsersNewlyMapped  
 INSERT INTO #tblSkillUsersNewlyMapped (Skill_ID,User_Id)   
    SELECT @skillId,User_Id FROM #tblUserIdsNotInSkillMapping    
    
    truncate table #tblUserIdsNotInSkillMapping    
    SET @skillLoopCounter = @skillLoopCounter + 1            
   END      
    
    SET @assignCompulsoryModule = 1    
  END     
 COMMIT TRANSACTION    
END TRY    
BEGIN CATCH    
 IF(@@TRANCOUNT > 0)    
  ROLLBACK TRANSACTION;    
 THROW    
END CATCH    
    
    
SELECT @SkillAssignmentCount    
SELECT @assignCompulsoryModule    
SELECT Skill_Id FROM #tblSkillIds    
SELECT User_Id FROM #tblUserIds    
SELECT Skill_Id, User_Id FROM #tblSkillUsersNewlyMapped  
    
    
END    
  