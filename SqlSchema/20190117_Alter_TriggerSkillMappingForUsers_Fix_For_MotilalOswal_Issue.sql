ALTER   PROCEDURE [dbo].[TriggerSkillMappingForUsers]
	@mappingID INT
AS

BEGIN

DECLARE @tblUserIds TABLE (Id INT IDENTITY(1,1),User_Id INT NOT NULL)
DECLARE @tblSkillIds TABLE (Id INT IDENTITY(1,1),Skill_Id INT NOT NULL)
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

		INSERT INTO @tblUserIds 
		SELECT User_Id from User_Meta_Data 
		INNER JOIN UDFS_Mapping_Field_Value_Associations ON User_Meta_Data.Field_Id = UDFS_Mapping_Field_Value_Associations.Field_Id AND User_Meta_Data.Field_Value = UDFS_Mapping_Field_Value_Associations.List_Item_Id
		INNER JOIN Organisation_Meta_Data_Definitions ON User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		WHERE Mapping_Id=@mappingID AND Field_Type = 'List' AND ISNUMERIC(TRY_PARSE(Field_Value AS INT)) = 1 
		GROUP BY User_Id HAVING count(DISTINCT UDFS_Mapping_Field_Value_Associations.field_Id) = @fieldIdCount

		INSERT INTO @tblSkillIds select DISTINCT Skill_Id from UDFS_Mapping_Skill_Associations where Mapping_Id = @mappingID 

		SET @userIdCount = (select count(User_Id) from @tblUserIds)
		SET @skillIdCount = (select count(Skill_Id) from @tblSkillIds)

		IF @userIdCount > 0 AND @skillIdCount > 0 AND ISNULL(@userRoleName,'') != ''
		BEGIN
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
				  (@skillId,@userId,@userContext,0,GETUTCDATE(),@userRoleName,0)  
  
				  SET @SkillAssignmentCount = @SkillAssignmentCount + 1  
				 END  
				 SET @skillLoopCounter = @skillLoopCounter + 1        
				END  
  
			   SET @skillLoopCounter = 1        
			   SET @userLoopCounter = @userLoopCounter + 1  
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
SELECT Skill_Id FROM @tblSkillIds
SELECT User_Id FROM @tblUserIds


END



GO


