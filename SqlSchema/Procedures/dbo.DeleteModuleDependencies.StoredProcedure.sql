SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleDependencies]    
 @moduleId INT
AS  
	BEGIN      
      
	BEGIN TRY      
	 BEGIN TRANSACTION      

		DECLARE @moduleType INT

		--ModuleType
		DECLARE @moduleType_LIVE INT = 2
		DECLARE @moduleType_CLASSROOM INT = 4
	
		DECLARE @moduleBatchIds NVARCHAR(MAX) = ''

		DECLARE @str_moduleId NVARCHAR(20) 
		SET @str_moduleId = CAST(@moduleId AS NVARCHAR(20))

		DECLARE @whereConditionForModule_Id NVARCHAR(MAX)      
		SET @whereConditionForModule_Id = 'WHERE Module_Id = ' + @str_moduleId

		DECLARE @whereConditionForPrerequisitesModule_Id NVARCHAR(MAX)      
		SET @whereConditionForPrerequisitesModule_Id = 'WHERE Module_Id = ' + @str_moduleId  + ' OR Module_Prerequisites.Prerequesite_Module_Id = '+ @str_moduleId

		DECLARE @whereConditionForRemedialCoursesModule_Id NVARCHAR(MAX)      
		SET @whereConditionForRemedialCoursesModule_Id = 'WHERE Module_Id = ' + @str_moduleId  + ' OR Module_Remedial_Courses.Remedial_Module_Id = '+ @str_moduleId  

		DECLARE @whereConditionForLiveModule_Id NVARCHAR(MAX)      
		SET @whereConditionForLiveModule_Id = 'WHERE Live_Module_Id = ' + @str_moduleId  
				
		-- Remove module associations
		EXEC InsertToDeletedTable 'Module_Prerequisites',@whereConditionForPrerequisitesModule_Id;      
		DELETE FROM Module_Prerequisites WHERE Module_Id = @moduleId OR Module_Prerequisites.Prerequesite_Module_Id = @moduleId
	
		EXEC InsertToDeletedTable 'Module_Remedial_Courses',@whereConditionForRemedialCoursesModule_Id;      
		DELETE FROM Module_Remedial_Courses WHERE Module_Id = @moduleId OR Module_Remedial_Courses.Remedial_Module_Id = @moduleId
	
		EXEC InsertToDeletedTable 'Module_Attribute_Values',@whereConditionForModule_Id;      
		DELETE FROM Module_Attribute_Values WHERE Module_Id = @moduleId
		
		DELETE FROM Module_Audience_MOOC_Metadata WHERE Module_Id = @moduleId

		SELECT @moduleType = ISNULL(Module_Type, 0) FROM Modules WHERE Module_ID  = @moduleId

		IF(@moduleType_CLASSROOM = @moduleType)
		BEGIN
				DECLARE @File_Attachment_Ids NVARCHAR(MAX) = ''
				SET @File_Attachment_Ids =
				(
					SELECT DISTINCT STRING_AGG(fileAttachments.Attachment_Id ,',') FROM File_Attachments fileAttachments
					WHERE fileAttachments.Attachment_Context_Id =  @moduleId AND fileAttachments.Attachment_Context_Type = 8 
				)		

				DECLARE @whereConditionForFileAttachments NVARCHAR(MAX)      
				SET @whereConditionForFileAttachments = 'WHERE Attachment_Id in  (' + @File_Attachment_Ids +')'

				EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForFileAttachments;      
				DELETE fileAttachmentPages FROM File_Attachment_Pages fileAttachmentPages WHERE fileAttachmentPages.Attachment_Id	IN (Select Value from STRING_SPLIT(@File_Attachment_Ids,','))
			
				EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForFileAttachments;      
				DELETE fileAttachments FROM File_Attachments fileAttachments WHERE fileAttachments.Attachment_Id IN (Select Value from STRING_SPLIT(@File_Attachment_Ids,','))
			
				SET @moduleBatchIds =
					(
						SELECT DISTINCT STRING_AGG(Batch_ID,',') FROM Module_Batches WHERE Module_Id = @moduleId
					)
				
				IF(@moduleBatchIds IS NOT NULL AND @moduleBatchIds <> '')
					EXEC DeleteModuleBatches @moduleBatchIds
		END

		IF(@moduleType_LIVE = @moduleType)
		BEGIN
			EXEC InsertToDeletedTable 'Live_Module_Configuration',@whereConditionForLiveModule_Id;      
			DELETE FROM Live_Module_Configuration WHERE Live_Module_Id = @moduleId
		END	

		EXEC InsertToDeletedTable 'Learner_Module_Summary',@whereConditionForModule_Id;      
		DELETE FROM Learner_Module_Summary WHERE Module_Id = @moduleId
	 COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH            
END

GO

  
