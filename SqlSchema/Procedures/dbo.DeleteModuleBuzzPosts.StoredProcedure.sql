SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleBuzzPosts]    
 @moduleId NVARCHAR(MAX)
AS  
BEGIN   
	BEGIN TRY      
		BEGIN TRANSACTION		
				DECLARE @moduleBuzzPostIds NVARCHAR(MAX) = ''

				--Buzz
				DECLARE @BuzzContextType_BUZZ INT = 2
				DECLARE @BuzzContextType_BUZZ_COMMENT_ATTACHMENT INT = 5

				-- Related BuzzPost for the Module
				SET @moduleBuzzPostIds =
				(
					SELECT STRING_AGG(BuzzPost_Id,',') FROM BuzzPosts WHERE Buzz_Context_Id = @moduleId AND BuzzPost_Share_Type = 7
				)

				IF(@moduleBuzzPostIds IS NOT NULL AND @moduleBuzzPostIds <> '')
				BEGIN	
					--DROP TABLE IF EXISTS ##tempBuzzPostIds	

					CREATE TABLE #tempBuzzPostIds
					(
						BuzzPost_Id INT
					)
		
					INSERT INTO #tempBuzzPostIds
						SELECT Value FROM STRING_SPLIT(@moduleBuzzPostIds, ',')

					CREATE TABLE #tempFileAttachmentIds
					(
						Attachment_Id INT
					)
		
					INSERT INTO #tempFileAttachmentIds
						SELECT Attachment_Id FROM File_Attachments FileAttachments INNER JOIN #tempBuzzPostIds 
					 ON #tempBuzzPostIds.BuzzPost_Id = FileAttachments.Attachment_Context_Id WHERE 
					FileAttachments.Attachment_Context_Type IN (@BuzzContextType_BUZZ, @BuzzContextType_BUZZ_COMMENT_ATTACHMENT)

					DECLARE @File_Attachment_Ids NVARCHAR(MAX) = ''
					SET @File_Attachment_Ids =
					(
						SELECT DISTINCT STRING_AGG(Attachment_Id ,',') FROM #tempFileAttachmentIds
					)	
					DECLARE @whereConditionForFileAttachments NVARCHAR(MAX)      
					SET @whereConditionForFileAttachments = 'WHERE Attachment_Id = ' + @File_Attachment_Ids
					IF(@moduleBuzzPostIds IS NOT NULL AND @moduleBuzzPostIds <> '')
					BEGIN	
						EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForFileAttachments;      
						DELETE fileAttachmentPages FROM File_Attachment_Pages fileAttachmentPages INNER JOIN #tempFileAttachmentIds
						ON #tempFileAttachmentIds.Attachment_Id = fileAttachmentPages.Attachment_Id
			
						EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForFileAttachments;      
						DELETE fileAttachments FROM File_Attachments fileAttachments INNER JOIN #tempFileAttachmentIds
						ON #tempFileAttachmentIds.Attachment_Id = fileAttachments.Attachment_Id
			
					END
					
					DECLARE @whereConditionForBuzzPost_Id NVARCHAR(MAX)   					
					SET @whereConditionForBuzzPost_Id = 'WHERE BuzzPost_Id IN (' + @moduleBuzzPostIds +')'

					EXEC InsertToDeletedTable 'BuzzPost_Audience',@whereConditionForBuzzPost_Id;
					DELETE BuzzPost_Audience FROM  BuzzPost_Audience INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
					
					--Commenting this as it is related to K12
					--EXEC InsertToDeletedTable 'BuzzPost_Batches',@whereConditionForBuzzPost_Id;
					--DELETE BuzzPost_Batches FROM  BuzzPost_Batches INNER JOIN #tempBuzzPostIds 
					--	ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Batches.BuzzPost_Id

					EXEC InsertToDeletedTable 'BuzzPost_Comments',@whereConditionForBuzzPost_Id;
					DELETE BuzzPost_Comments FROM  BuzzPost_Comments INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Comments.BuzzPost_Id

					EXEC InsertToDeletedTable 'BuzzPost_Views',@whereConditionForBuzzPost_Id;
					DELETE BuzzPost_Views FROM  BuzzPost_Views INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Views.BuzzPost_Id

					EXEC InsertToDeletedTable 'BuzzPost_Attachment_Pages',@whereConditionForBuzzPost_Id;
					DELETE BuzzPost_Attachment_Pages FROM  BuzzPost_Attachment_Pages INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Attachment_Pages.BuzzPost_Id

					EXEC InsertToDeletedTable 'BuzzPost_Attachments',@whereConditionForBuzzPost_Id;
					DELETE BuzzPost_Attachments FROM  BuzzPost_Attachments INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Attachments.BuzzPost_Id					

					EXEC InsertToDeletedTable 'BuzzPosts',@whereConditionForBuzzPost_Id;
					DELETE BuzzPosts FROM  BuzzPosts INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPosts.BuzzPost_Id
				END
		COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH      
      
END

GO