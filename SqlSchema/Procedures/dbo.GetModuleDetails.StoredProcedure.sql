SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetModuleDetails]    
 @moduleId INT
AS  
      
BEGIN      
	--ModuleState
	DECLARE @moduleState_DRAFT INT = 1

	--ModuleType
	DECLARE @moduleType_LIVE INT = 2
	DECLARE @moduleType_CLASSROOM INT = 4

	--ContextType
	DECLARE @ContextType_MODULE_ATTACHMENT INT = 8
	DECLARE @ContextType_BATCH_ATTACHMENT INT = 7

	--ActivityType
	DECLARE @ActivityType_DIGITALWHITEBOARD INT = 1
	DECLARE @ActivityType_ASSIGNMENT INT = 2
	DECLARE @ActivityType_QUIZ INT = 3 
	DECLARE @ActivityType_VIDEO INT = 8
	DECLARE @ActivityType_INTERACTIVE INT = 9
	DECLARE @ActivityType_FLASHCARD INT = 12

	--Buzz
	DECLARE @BuzzContextType_BUZZ INT = 2
	DECLARE @BuzzContextType_BUZZ_COMMENT_ATTACHMENT INT = 5

	CREATE TABLE #tempActivityDetails
	(
		Activity_ID INT,
		Activity_Type INT
	)

	CREATE TABLE #tempBuzzPostDetails
	(
		BuzzPost_Id INT
	)

	DECLARE @moduleReopened BIT = 0
	DECLARE @moduleType INT
	DECLARE @moduleState INT

	SELECT @moduleType = Module_Type,
		   @moduleState = Module_State, 
		   @moduleReopened = CASE WHEN Module_Metadata IS NOT NULL AND ISJSON(Module_Metadata) > 0 THEN CAST(ISNULL(JSON_VALUE(Module_Metadata,'$.isReopened'),0) AS BIT) 
								  ELSE 0  END 
	FROM Modules WHERE Module_ID  = @moduleId

	IF(@moduleState <> @moduleState_DRAFT OR @moduleReopened = 1 OR @moduleType IN (@moduleType_LIVE, @moduleType_CLASSROOM))
	BEGIN 	
		SELECT CASE WHEN EXISTS (SELECT Module_Id FROM Module_Batches WHERE Module_ID = @moduleId) THEN 1 ELSE 0 END as hasModuleBatches 

		SELECT Orginal_File_Url as url FROM File_Attachments 
				WHERE Attachment_Context_Type = @ContextType_MODULE_ATTACHMENT AND Attachment_Context_ID = @moduleId
				AND Orginal_File_Url is not NULL AND Orginal_File_Url <> ''
		UNION
		SELECT Orginal_File_Url as url FROM File_Attachments INNER JOIN Module_Batches
				ON File_Attachments.Attachment_Context_Id = Module_Batches.Batch_Id AND MODULE_ID = @moduleId
				WHERE Attachment_Context_Type = @ContextType_BATCH_ATTACHMENT
				AND Orginal_File_Url is not NULL AND Orginal_File_Url <> ''	
	
		SELECT Module_SessionRecord_Id as SessionRecordId from Batch_Sessions WHERE Batch_Sessions.MODULE_ID = @moduleId

		SELECT User_Id as userId from MODULE_AUDIENCES WHERE Module_Id = @moduleId
	END
	INSERT INTO #tempActivityDetails
		SELECT Activities.Activity_ID, Activities.Activity_Type_ID 
				FROM Activities INNER JOIN Module_Activities_Mapping 
				ON Activities.Activity_ID = Module_Activities_Mapping.Activity_ID AND Module_Activities_Mapping.Module_ID = @moduleId

	SELECT Original_File_Url as documentURL from Document_Activity_Details DocumentActivityDetails INNER JOIN #tempActivityDetails 
		 ON #tempActivityDetails.Activity_ID = DocumentActivityDetails.Activity_Id AND
			#tempActivityDetails.Activity_Type IN (@ActivityType_VIDEO, @ActivityType_DIGITALWHITEBOARD, @ActivityType_FLASHCARD) WHERE Original_File_Url IS NOT NULL AND Original_File_Url <> ''

	SELECT Page_URL as pageURL FROM Document_Activity_Pages DocumentActivityPages INNER JOIN #tempActivityDetails 
		 ON #tempActivityDetails.Activity_ID = DocumentActivityPages.Activity_Id AND
			#tempActivityDetails.Activity_Type IN (@ActivityType_VIDEO, @ActivityType_DIGITALWHITEBOARD, @ActivityType_FLASHCARD) WHERE Page_URL IS NOT NULL AND Page_URL <> ''

	SELECT FlashCardPageItems.Item_Media_Resource as itemMediaResource FROM FlashCard_Page_Items FlashCardPageItems INNER JOIN #tempActivityDetails 
		 ON #tempActivityDetails.Activity_ID = FlashCardPageItems.FlashCard_Activity_Id WHERE 
			Item_Media_Resource IS NOT NULL AND Item_Media_Resource <> ''

	INSERT INTO #tempBuzzPostDetails
		SELECT BuzzPost_Id FROM BuzzPosts WHERE Buzz_Context_Id = @moduleId AND BuzzPost_Share_Type = 7
		
	SELECT BuzzPost_Id as buzzpostIds FROM #tempBuzzPostDetails

	SELECT Comment_Id as buzzpostCommentIds FROM #tempBuzzPostDetails INNER JOIN BuzzPost_Comments 
		ON #tempBuzzPostDetails.BuzzPost_Id = BuzzPost_Comments.BuzzPost_Id

	SELECT BuzzPostAttachments.Orginal_File_Url as BuzzPostfileurl FROM BuzzPost_Attachments BuzzPostAttachments INNER JOIN #tempBuzzPostDetails 
		 ON #tempBuzzPostDetails.BuzzPost_Id = BuzzPostAttachments.BuzzPost_Id WHERE 
			Orginal_File_Url IS NOT NULL AND Orginal_File_Url <> ''

	SELECT BuzzPostAttachmentPages.Page_Url as BuzzPostpageurl FROM BuzzPost_Attachment_Pages BuzzPostAttachmentPages INNER JOIN #tempBuzzPostDetails 
		 ON #tempBuzzPostDetails.BuzzPost_Id = BuzzPostAttachmentPages.BuzzPost_Id WHERE 
			Page_Url IS NOT NULL AND Page_Url <> ''

	SELECT FileAttachments.Orginal_File_Url as BuzzPostattachfileurl, FileAttachments.Attachment_MetaData as AttachmentMetaData FROM File_Attachments FileAttachments INNER JOIN #tempBuzzPostDetails 
		 ON #tempBuzzPostDetails.BuzzPost_Id = FileAttachments.Attachment_Context_Id WHERE 
		FileAttachments.Attachment_Context_Type IN (@BuzzContextType_BUZZ, @BuzzContextType_BUZZ_COMMENT_ATTACHMENT)

	SELECT Activity_ID as activityId FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_ASSIGNMENT

END

  
GO