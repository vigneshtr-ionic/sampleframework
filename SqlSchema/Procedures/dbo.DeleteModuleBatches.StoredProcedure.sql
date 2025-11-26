/****** Object:  StoredProcedure [dbo].[DeleteModuleBatches]    Script Date: 24-06-2025 08:44:33 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleBatches]
 @moduleBatchIds NVARCHAR(MAX)
AS
BEGIN
	BEGIN TRY
	 BEGIN TRANSACTION
		IF(@moduleBatchIds IS NOT NULL AND @moduleBatchIds <> '')
		BEGIN
			DECLARE @whereConditionForBatch_Id NVARCHAR(MAX);
			SET @whereConditionForBatch_Id = 'WHERE Batch_Id IN (' + @moduleBatchIds +')';
			DECLARE @batchAttachment INT = 7, @sessionProof INT = 26;

			DROP TABLE IF EXISTS #tempBatches

			CREATE TABLE #tempBatches
			(
				Batch_ID INT
			)

			INSERT INTO #tempBatches
				SELECT Value FROM STRING_SPLIT(@moduleBatchIds, ',')

			DROP TABLE IF EXISTS #tempFileAttachments
			DROP TABLE IF EXISTS #tempSessionIds

			CREATE TABLE #tempFileAttachments
			(
				Attachment_Id INT
			);
			CREATE TABLE #tempSessionIds
			(
				SessionId INT
			)

			INSERT INTO #tempSessionIds
				SELECT DISTINCT BS.Module_SessionRecord_Id AS SessionId FROM Batch_Sessions BS
				INNER JOIN #tempBatches ON #tempBatches.Batch_ID = BS.Batch_id

			DECLARE @sessionIds NVARCHAR(MAX),@whereConditionForSessionIds NVARCHAR(MAX);
			SET @sessionIds =(SELECT DISTINCT STRING_AGG(SessionId,',') FROM #tempSessionIds);
			SET @whereConditionForSessionIds = 'WHERE [Session_Id] IN (' + @sessionIds +')';

			SELECT SI.* FROM Session_Instructors SI
			INNER JOIN Batch_Sessions BS ON BS.Module_SessionRecord_Id = SI.[Session_Id]
			INNER JOIN #tempBatches ON #tempBatches.Batch_ID = BS.Batch_id

			INSERT INTO #tempFileAttachments
				SELECT DISTINCT fileAttachments.Attachment_Id FROM File_Attachments fileAttachments
				INNER JOIN #tempBatches ON fileAttachments.Attachment_Context_Id = #tempBatches.Batch_Id AND fileAttachments.Attachment_Context_Type = @batchAttachment

			INSERT INTO #tempFileAttachments
				SELECT DISTINCT fileAttachments.Attachment_Id FROM File_Attachments fileAttachments
				INNER JOIN #tempSessionIds ON fileAttachments.Attachment_Context_Id = #tempSessionIds.SessionId AND fileAttachments.Attachment_Context_Type = @sessionProof

			DECLARE @fileAttachmentIds NVARCHAR(MAX);
			SET @fileAttachmentIds =(SELECT DISTINCT STRING_AGG(Attachment_Id,',') FROM #tempFileAttachments);
			DECLARE @whereConditionForFileAttachments_Id NVARCHAR(MAX)
			SET @whereConditionForFileAttachments_Id = 'WHERE Attachment_Id IN (' + @fileAttachmentIds +')'

			EXEC InsertToDeletedTable 'Session_Instructors',@whereConditionForSessionIds;
			DELETE Session_Instructors FROM Session_Instructors INNER JOIN #tempSessionIds ON #tempSessionIds.SessionId = Session_Instructors.[Session_Id]

			EXEC InsertToDeletedTable 'Module_Batch_Instructors',@whereConditionForBatch_Id;
			DELETE Module_Batch_Instructors FROM Module_Batch_Instructors INNER JOIN #tempBatches ON #tempBatches.Batch_ID = Module_Batch_Instructors.Batch_ID

			EXEC InsertToDeletedTable 'Batch_Sessions',@whereConditionForBatch_Id;
			DELETE batchSessions FROM Batch_Sessions batchSessions INNER JOIN #tempBatches ON #tempBatches.Batch_ID = batchSessions.Batch_ID

			EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForFileAttachments_Id;
			DELETE fileAttachmentPages FROM File_Attachment_Pages fileAttachmentPages INNER JOIN #tempFileAttachments ON
			fileAttachmentPages.Attachment_Id = #tempFileAttachments.Attachment_Id

			EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForFileAttachments_Id;
			DELETE fileAttachments FROM File_Attachments fileAttachments INNER JOIN #tempFileAttachments ON
			fileAttachments.Attachment_Id = #tempFileAttachments.Attachment_Id

			EXEC InsertToDeletedTable 'Module_Nomination_Invitees',@whereConditionForBatch_Id;
			DELETE Module_Nomination_Invitees FROM Module_Nomination_Invitees INNER JOIN #tempBatches ON Module_Nomination_Invitees.Batch_ID = #tempBatches.Batch_ID

			EXEC InsertToDeletedTable 'Module_Batches',@whereConditionForBatch_Id;
			DELETE Module_Batches FROM Module_Batches INNER JOIN #tempBatches ON Module_Batches.Batch_ID = #tempBatches.Batch_ID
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
