


IF EXISTS (SELECT 1 FROM Application_Settings where Setting_Id = 33 AND JSON_VALUE(Setting_Value, '$.webEntitlements.isOrgAnalyticsEnabled') IS NOT NULL)
BEGIN
	PRINT 'Now Removing --- "webEntitlements.isOrgAnalyticsEnabled" property'; 
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.isOrgAnalyticsEnabled', NULL)
	where Setting_Id = 33 
	AND JSON_VALUE(Setting_Value, '$.webEntitlements.isOrgAnalyticsEnabled') IS NOT NULL;
END
ELSE 
	PRINT 'Already Removed --- "webEntitlements.isOrgAnalyticsEnabled" property';
	
GO
---- End of Script 1


CREATE OR ALTER VIEW [dbo].[User_Sessions_View] AS
 select User_Id,Session_Identifier,Login_Time,Logout_Time,Performed_Logout,Browser_Details,Updated_On,Client_IP from user_sessions
 union all
 select User_Id,Session_Identifier,Login_Time,Logout_Time,Performed_Logout,Browser_Details,Updated_On,Client_IP from user_sessions_archived
Go
---- End of Script 2


IF COL_LENGTH('Quiz_Participants', 'Identity_Result_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants]
            ADD
                Identity_Result_Score decimal(18, 2) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants', 'Identity_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants]
            ADD
                Identity_Result nvarchar(50) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants', 'Identity_Updated_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants]
            ADD
                Identity_Updated_By int NULL
    END
GO

IF COL_LENGTH('Quiz_Participants', 'Identity_Updated_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants]
            ADD
                Identity_Updated_On datetime NULL
    END
GO

IF COL_LENGTH('Quiz_Participants', 'Modified_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants]
            ADD
                Modified_Result nvarchar(50) NULL
    END
GO

--Adding columns to Quiz_Participants_Deleted table

IF COL_LENGTH('Quiz_Participants_Deleted', 'Identity_Result_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Deleted]
            ADD
                Identity_Result_Score decimal(18, 2) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Deleted', 'Identity_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Deleted]
            ADD
                Identity_Result nvarchar(50) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Deleted', 'Identity_Updated_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Deleted]
            ADD
                Identity_Updated_By int NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Deleted', 'Identity_Updated_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Deleted]
            ADD
                Identity_Updated_On datetime NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Deleted', 'Modified_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Deleted]
            ADD
                Modified_Result nvarchar(50) NULL
    END
GO


--Adding columns to Quiz_Participants_Past_Attempts table

IF COL_LENGTH('Quiz_Participants_Past_Attempts', 'Identity_Result_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts]
            ADD
                Identity_Result_Score decimal(18, 2) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts', 'Identity_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts]
            ADD
                Identity_Result nvarchar(50) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts', 'Identity_Updated_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts]
            ADD
                Identity_Updated_By int NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts', 'Identity_Updated_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts]
            ADD
                Identity_Updated_On datetime NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts', 'Modified_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts]
            ADD
                Modified_Result nvarchar(50) NULL
    END
GO


--Adding columns to Quiz_Participants_Past_Attempts_DELETED table

IF COL_LENGTH('Quiz_Participants_Past_Attempts_DELETED', 'Identity_Result_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_DELETED]
            ADD
                Identity_Result_Score decimal(18, 2) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_DELETED', 'Identity_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_DELETED]
            ADD
                Identity_Result nvarchar(50) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_DELETED', 'Identity_Updated_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_DELETED]
            ADD
                Identity_Updated_By int NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_DELETED', 'Identity_Updated_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_DELETED]
            ADD
                Identity_Updated_On datetime NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_DELETED', 'Modified_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_DELETED]
            ADD
                Modified_Result nvarchar(50) NULL
    END
GO

--Adding columns to Quiz_Participants_Past_Attempts_Archive table

IF COL_LENGTH('Quiz_Participants_Past_Attempts_Archive', 'Identity_Result_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_Archive]
            ADD
                Identity_Result_Score decimal(18, 2) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_Archive', 'Identity_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_Archive]
            ADD
                Identity_Result nvarchar(50) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_Archive', 'Identity_Updated_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_Archive]
            ADD
                Identity_Updated_By int NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_Archive', 'Identity_Updated_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_Archive]
            ADD
                Identity_Updated_On datetime NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_Archive', 'Modified_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_Archive]
            ADD
                Modified_Result nvarchar(50) NULL
    END
GO
---- End of Script 3


CREATE OR ALTER PROCEDURE [dbo].[ArchiveModules]
	-- Add the parameters for the stored procedure here
	@moduleIdsJson NVARCHAR(MAX),
	@adminUserId INT
AS
BEGIN
	DECLARE @now datetime = GETUTCDATE();
	DECLARE @error nvarchar(max) = NULL;
	
	CREATE TABLE #tblInputModuleIds
	(
	  Module_Id INT
	);

	CREATE TABLE #tblModuleAudiences
	(
		Module_Id INT,
		User_Id INT
	);

	CREATE TABLE #tblLeaderboardPoints
	(
		User_Id INT,
		Points decimal(18,2)
	)

	CREATE TABLE #tblModuleActivities
	(
		Module_Id INT,
		Activity_Id int,
		Activity_Type_Id int
	);

	CREATE TABLE #assignmentIdsToRemoveNotifications
	(
		Assignment_Id int
	);

	CREATE TABLE #journeyDetails
	(
		User_Id INT,
		Journey_Id INT
	)

	CREATE TABLE #tblJourneyModuleCounts
	(
		journeyId INT,
		moduleCount INT
	)

	CREATE TABLE #tmpJourneyModule
	(
		userId INT,
		journeyId INT,
		moduleId INT,
		isComplete BIT
	)

	INSERT INTO #tblInputModuleIds
		SELECT DISTINCT value FROM OPENJSON(@moduleIdsJson,'$')
		INNER JOIN Modules on Modules.Module_ID = value

	INSERT INTO #journeyDetails
		SELECT DISTINCT Journey_Modules.Journey_Id,User_id FROM Journey_Modules
		JOIN Journey_Users on Journey_Users.Journey_Id = Journey_Modules.Journey_Id
		INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Journey_Modules.Module_Id


	INSERT INTO #tblJourneyModuleCounts
		SELECT Journey_Modules.Journey_Id,count(Module_Id) 
		from Journey_Modules
		JOIN #journeyDetails on Journey_Modules.Journey_Id = #journeyDetails.Journey_Id
		group by Journey_Modules.Journey_Id

	INSERT INTO #tmpJourneyModule
	Select
	ma.User_Id,
	jm.Journey_Id,
	jm.module_id,
	ma.Is_Complete
	From
	Journey_Modules jm
	INNER JOIN Module_Audiences ma ON jm.Module_Id = ma.Module_ID
	INNER JOIN #journeyDetails ON jm.Journey_Id = #journeyDetails.Journey_Id


	IF EXISTS(SELECT 1 FROM #tblInputModuleIds)
	BEGIN TRY
 
      BEGIN TRANSACTION

			--Activities of the module
			INSERT INTO #tblModuleActivities
				 ( Module_Id, Activity_Id, Activity_Type_Id )
			SELECT distinct Module_Activities_Mapping.Module_Id, Activities.Activity_Id, Activities.Activity_Type_ID FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID 
			INNER JOIN #tblInputModuleIds on Module_Activities_Mapping.Module_ID = #tblInputModuleIds.Module_Id

			INSERT INTO #assignmentIdsToRemoveNotifications
				( Assignment_Id )
			SELECT distinct #tblModuleActivities.Activity_Id
			FROM #tblModuleActivities
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			INSERT INTO #tblModuleAudiences
				SELECT Module_Audiences.Module_Id,User_ID from Module_Audiences
				INNER JOIN #tblInputModuleIds on Module_Audiences.Module_ID = #tblInputModuleIds.Module_Id

				INSERT INTO Module_Audiences_Archive
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On, Started_On, Last_Accessed_On, Average_Score,Archival_Type )
				SELECT Module_Audiences.Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now, Started_On, Last_Accessed_On, Average_Score, 2 -- Module-Archival
				FROM Module_Audiences
				INNER JOIN #tblInputModuleIds
					on #tblInputModuleIds.Module_Id = Module_Audiences.Module_ID

			--removing module usage entries for users
			--tables to remove records
	
			--1. Participant_Activity_Engagement_Analytics
			INSERT INTO Participant_Activity_Engagement_Analytics_Archive
				 ( Participant_Id, Participant_Session_Id, Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, Updated_On,Archived_On )
			SELECT Participant_Id, Participant_Session_Id, Participant_Activity_Engagement_Analytics.Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata,Updated_On, @now
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id

			DELETE Participant_Activity_Engagement_Analytics
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id

			--2. Learner_Activity_Completion
			INSERT INTO Learner_Activity_Completion_Archive
				 ( Activity_Id, User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent, Updated_On, Archived_On )
			SELECT Learner_Activity_Completion.Activity_Id, Learner_Activity_Completion.User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent,Updated_On,  @now
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id

			DELETE Learner_Activity_Completion
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id

			--3. Learner_Activity_Analytics
			INSERT INTO Learner_Activity_Analytics_Archive
				 ( Analytics_Id, User_Id, Activity_Id, Start_Time, End_Time, Meta_Data, Updated_On,Is_Accessed_Online, Archived_On )
			SELECT Analytics_Id, Learner_Activity_Analytics.User_Id, Learner_Activity_Analytics.Activity_Id, Start_Time, End_Time, Meta_Data, Updated_On,Is_Accessed_Online, @now	
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id

			DELETE Learner_Activity_Analytics
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id

			--4. Learner_Module_Summary
			INSERT INTO Learner_Module_Summary_Archive
				 ( Module_Id, User_Id, Completed_Activities, Updated_On, Archived_On )
			SELECT Learner_Module_Summary.Module_Id, Learner_Module_Summary.User_Id, Completed_Activities,Updated_On, @now
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputModuleIds on Learner_Module_Summary.Module_Id = #tblInputModuleIds.Module_Id

			DELETE Learner_Module_Summary
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputModuleIds on Learner_Module_Summary.Module_Id = #tblInputModuleIds.Module_Id

			--5. Quiz_Participants
			INSERT INTO Quiz_Participants_Archive
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, @now, Timespent
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--6 Quiz_Participant_Answers
			INSERT INTO Quiz_Participant_Answers_Archive
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On,Archived_On, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings,Updated_On, @now, Participant_Answer_Data
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--7. Quiz_Participants_Past_Attempts 
			INSERT INTO Quiz_Participants_Past_Attempts_Archive
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent, Attempt_Number, Identity_Result_Score, Identity_Result, Identity_Updated_By, Identity_Updated_On, Modified_Result )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status,Updated_On, @now, Timespent, Attempt_Number, Identity_Result_Score, Identity_Result, Identity_Updated_By, Identity_Updated_On, Modified_Result
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants_Past_Attempts
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ
	
			--8. Quiz_Participant_Answers_Past_Attempts
			INSERT INTO Quiz_Participant_Answers_Past_Attempts_Archive
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On,Archived_On, Attempt_Number, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings,Updated_On, @now, Attempt_Number, Participant_Answer_Data
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers_Past_Attempts
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--9. Question_User_Responses --FLAHSCARD
			INSERT INTO Question_User_Responses_Archive
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On,Archived_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData,Question_User_Responses.Updated_On, @now
			FROM  Question_User_Responses
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD


			INSERT INTO File_Attachment_Pages_Archive 
				 ( Attachment_Id, Page_Sequence, Page_Url, Page_Size, Updated_On,Archived_On )
			SELECT File_Attachment_Pages.Attachment_Id, Page_Sequence, Page_Url, Page_Size,File_Attachment_Pages.Updated_On, @now
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE File_Attachment_Pages
			FROM  File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT


			INSERT INTO File_Attachments_Archive 
				 ( Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable, Updated_On,Archived_On, Uploaded_By, Uploaded_For )
			SELECT Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable,Question_User_Responses.Updated_On, @now, Uploaded_By, Uploaded_For
			FROM File_Attachments
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			DELETE File_Attachments
			FROM  File_Attachments
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			--12. Question_User_Responses - ASSIGNMENT
			INSERT INTO Question_User_Responses_Archive
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On,Archived_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData,Question_User_Responses.Updated_On, @now
			FROM  Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--13. Assignment_Participants
			INSERT INTO Assignment_Participants_Archive
				 ( Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On,Archived_On )
			SELECT Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On,@now
			FROM Assignment_Participants
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Assignment_Participants
			FROM Assignment_Participants
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--14. Question_User_Responses - INTERACTIVE_VIDEO
			INSERT INTO Question_User_Responses_Archive
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On,Archived_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData,Question_User_Responses.Updated_On, @now
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO

			DELETE Question_User_Responses
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO
			

			--16. User_Certificates
			INSERT INTO User_Certificates_Archive
				 ( User_Certificate_Id, User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, Updated_On,Archived_On, MetaData, Certificate_PDF_Url )
			SELECT User_Certificate_Id, User_Certificates.User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until,Updated_On, @now, MetaData, Certificate_PDF_Url
			FROM User_Certificates
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = User_Certificates.Certificate_Entity_Id
			WHERE User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE

			DELETE User_Certificates
			FROM User_Certificates
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = User_Certificates.Certificate_Entity_Id
			WHERE User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE





			DELETE ma from Module_Audiences ma
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = ma.Module_Id




			-- Content --
			-- 17. Module_Tag_Mapping
			INSERT INTO Module_Tag_Mapping_Archive
			(Tag_Id,Module_Id,Updated_On,Archived_On)
			SELECT Tag_Id,Module_Tag_Mapping.Module_Id,Updated_On,@now from Module_Tag_Mapping
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Module_Tag_Mapping.Module_Id

			DELETE mtm from Module_Tag_Mapping mtm
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = mtm.Module_Id

			-- 18. Module_User_Defined_Field_Associations
			INSERT INTO Module_User_Defined_Field_Associations_Archive
			(Module_Id,Field_Id,List_Item_Id,Updated_On,Archived_On)
			SELECT Module_User_Defined_Field_Associations.Module_Id,Field_Id,List_Item_Id,Updated_On,@now from Module_User_Defined_Field_Associations
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Module_User_Defined_Field_Associations.Module_Id

			DELETE mudfa from Module_User_Defined_Field_Associations mudfa
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = mudfa.Module_Id

			-- 19.
			INSERT INTO Module_Prerequisites_Archive
			(Module_Id,Prerequesite_Module_Id,Updated_On,Archived_On)
			SELECT Module_Prerequisites.Module_Id,Prerequesite_Module_Id,Updated_On,@now from Module_Prerequisites 
			INNER JOIN #tblInputModuleIds
				on (#tblInputModuleIds.Module_Id = Module_Prerequisites.Module_Id OR #tblInputModuleIds.Module_Id = Module_Prerequisites.Prerequesite_Module_Id)

			DELETE mp from Module_Prerequisites mp
			INNER JOIN #tblInputModuleIds
				on (#tblInputModuleIds.Module_Id = mp.Module_Id OR #tblInputModuleIds.Module_Id = mp.Prerequesite_Module_Id)

			-- 20.
			INSERT INTO Module_Remedial_Courses_Archive
			(Module_Id,Remedial_Module_Id,Updated_On,Archived_On)
			SELECT Module_Remedial_Courses.Module_Id,Remedial_Module_Id,Updated_On,@now from Module_Remedial_Courses 
			INNER JOIN #tblInputModuleIds
				on (#tblInputModuleIds.Module_Id = Module_Remedial_Courses.Module_Id OR #tblInputModuleIds.Module_Id = Module_Remedial_Courses.Remedial_Module_Id)

			DELETE mrc from Module_Remedial_Courses mrc
			INNER JOIN #tblInputModuleIds
				on (#tblInputModuleIds.Module_Id = mrc.Module_Id OR #tblInputModuleIds.Module_Id = mrc.Remedial_Module_Id)

			-- 21.
			INSERT INTO Module_Attribute_Values_Archive
			(Module_Id,Attribute_Id,Attribute_Value,Updated_On,Archived_On)
			SELECT Module_Attribute_Values.Module_Id,Attribute_Id,Attribute_Value,Updated_On,@now from Module_Attribute_Values 
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Module_Attribute_Values.Module_Id

			DELETE mav from Module_Attribute_Values mav
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = mav.Module_Id

			-- 22.
			INSERT INTO Module_Batch_Instructors_Archive
			(Module_Id,Batch_Id,Instructor_User_Id,Updated_On,Instructor_Rating,Archived_On)
			SELECT Module_Batch_Instructors.Module_Id,Batch_Id,Instructor_User_Id,Updated_On,Instructor_Rating,@now from Module_Batch_Instructors 
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Module_Batch_Instructors.Module_Id

			DELETE mbi from Module_Batch_Instructors mbi
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = mbi.Module_Id

			-- 23.
			INSERT INTO Batch_Sessions_Archive
			(Module_Id,Module_SessionRecord_Id,Session_Name,Session_Start_Date,Session_End_Date,Updated_On,Batch_id,Session_metadata,Archived_On)
			SELECT Batch_Sessions.Module_Id,Module_SessionRecord_Id,Session_Name,Session_Start_Date,Session_End_Date,Updated_On,Batch_id,Session_metadata,@now from Batch_Sessions 
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Batch_Sessions.Module_Id

			DELETE bs from Batch_Sessions bs
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = bs.Module_Id


			-- 24.
			INSERT INTO Module_Nomination_Invitees_Archive
			(Module_Id,User_Id,User_Status,User_Status_Date,Batch_Id,Archived_On)
			SELECT Module_Nomination_Invitees.Module_Id,User_Id,User_Status,User_Status_Date,Batch_Id,@now from Module_Nomination_Invitees 
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Module_Nomination_Invitees.Module_Id

			DELETE mni from Module_Nomination_Invitees mni
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = mni.Module_Id

			-- 25.
			INSERT INTO Module_Batches_Archive
			(Module_Id,Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData,Batch_Status,Updated_On,Created_By,Created_On,Archived_On)
			SELECT Module_Batches.Module_Id,Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData,Batch_Status,Updated_On,Created_By,Created_On,@now from Module_Batches 
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Module_Batches.Module_Id

			DELETE mb from Module_Batches mb
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = mb.Module_Id

			-- 26.
			INSERT INTO Journey_User_Module_Sequencing_Archive
			(Journey_Module_Key,Journey_Id,User_Id,Module_Start_Date,Module_End_Date,Updated_On,MetaData,Archived_On)
			SELECT Journey_User_Module_Sequencing.Journey_Module_Key,Journey_User_Module_Sequencing.Journey_Id,User_Id,Module_Start_Date,Module_End_Date,Journey_User_Module_Sequencing.Updated_On,MetaData,@now from Journey_User_Module_Sequencing 
			INNER JOIN Journey_Modules on Journey_User_Module_Sequencing.Journey_Id = Journey_Modules.Journey_Id
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Journey_Modules.Module_Id

			DELETE jums from Journey_User_Module_Sequencing jums
			INNER JOIN Journey_Modules on jums.Journey_Id = Journey_Modules.Module_Id
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Journey_Modules.Module_Id

			-- 27.
			INSERT INTO Journey_Modules_Archive
			(Journey_Module_Key,Journey_Id,Module_Id,Updated_On,Order_No,Added_On,Archived_On)
			SELECT Journey_Module_Key,Journey_Id,Journey_Modules.Module_Id,Updated_On,Order_No,Added_On,@now from Journey_Modules 
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Journey_Modules.Module_Id

			DELETE jm from Journey_Modules jm
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = jm.Module_Id

			-- 28. 
			INSERT INTO Journey_Mandatory_learning_Archive
			(Journey_Id,Learning_Item_Type,Learning_Item_Id,Meta_Data,Updated_On,Skill_Id,Order_No,Launch_Day,Archived_On)
			SELECT Journey_Mandatory_learning.Journey_Id,Learning_Item_Type,Learning_Item_Id,Meta_Data,Journey_Mandatory_learning.Updated_On,Skill_Id,Journey_Mandatory_learning.Order_No,Launch_Day,@now
			FROM Journey_Mandatory_learning 
			INNER JOIN Journey_Modules on Journey_Mandatory_learning.Journey_Id = Journey_Modules.Journey_Id
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Journey_Modules.Module_Id

			DELETE Journey_Mandatory_learning 
			FROM Journey_Mandatory_learning
			INNER JOIN Journey_Modules on Journey_Mandatory_learning.Journey_Id = Journey_Modules.Journey_Id
			INNER JOIN #tblInputModuleIds
				on #tblInputModuleIds.Module_Id = Journey_Modules.Module_Id
			

			-- 29.
			INSERT INTO Question_Collection_Archive
			(Question_Id,Question_Definition,Question_Context_Type,Question_Context_Id,Updated_On,Archived_On)
			SELECT Question_Id,Question_Definition,Question_Context_Type,Question_Context_Id,Updated_On,@now from Question_Collection 
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id AND Question_Collection.Question_Context_Type IN 
				(1,3,2)

				-- 30.
			INSERT INTO Assignment_Rubrics_Archive 
				 (Rubric_Id,Question_Id,Rubric_Definition,Created_By,Updated_On,Target_Score,Weightage,Archived_On)
			SELECT Rubric_Id,Assignment_Rubrics.Question_Id,Rubric_Definition,Created_By,Assignment_Rubrics.Updated_On,Target_Score,Weightage, @now
			FROM Assignment_Rubrics
			INNER JOIN Question_Collection on Assignment_Rubrics.Question_Id = Question_Collection.Question_Id AND Question_Collection.Question_Context_Type = 2
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id

			DELETE qc from Question_Collection qc
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = qc.Question_Context_Id AND qc.Question_Context_Type IN 
				(1,3,2)

			-- 31.
			INSERT INTO File_Attachment_Pages_Archive 
				 (Attachment_Id,Page_Sequence,Page_Url,Page_Size,Updated_On,Archived_On)
			SELECT File_Attachment_Pages.Attachment_Id, Page_Sequence, Page_Url, Page_Size,File_Attachment_Pages.Updated_On, @now
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type = 3 -- 3 - Assignment Question  
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = File_Attachments.Attachment_Context_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE File_Attachment_Pages
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type = 3 -- 3 - Assignment Question  
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = File_Attachments.Attachment_Context_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			-- 32.
			INSERT INTO File_Attachment_Pages_Archive 
				 (Attachment_Id,Page_Sequence,Page_Url,Page_Size,Updated_On,Archived_On)
			SELECT File_Attachment_Pages.Attachment_Id, Page_Sequence, Page_Url, Page_Size,File_Attachment_Pages.Updated_On, @now
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type = 6 -- 6 - Assignment   
			INNER JOIN #tblModuleActivities
				on File_Attachments.Attachment_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE File_Attachment_Pages
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type = 6 -- 6 - Assignment   
			INNER JOIN #tblModuleActivities
				on File_Attachments.Attachment_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			-- 33.
			INSERT INTO File_Attachment_Pages_Archive 
				 (Attachment_Id,Page_Sequence,Page_Url,Page_Size,Updated_On,Archived_On)
			SELECT File_Attachment_Pages.Attachment_Id, Page_Sequence, Page_Url, Page_Size,File_Attachment_Pages.Updated_On, @now
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type = 1 -- Activity   
			INNER JOIN #tblModuleActivities
				on File_Attachments.Attachment_Context_Id = #tblModuleActivities.Activity_Id

			DELETE File_Attachment_Pages
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type = 1 -- Activity   
			INNER JOIN #tblModuleActivities
				on File_Attachments.Attachment_Context_Id = #tblModuleActivities.Activity_Id

			-- 34.
			INSERT INTO File_Attachment_Pages_Archive 
				 (Attachment_Id,Page_Sequence,Page_Url,Page_Size,Updated_On,Archived_On)
			SELECT File_Attachment_Pages.Attachment_Id, Page_Sequence, Page_Url, Page_Size,File_Attachment_Pages.Updated_On, @now
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type = 8 -- Module   
			INNER JOIN #tblInputModuleIds
				on File_Attachments.Attachment_Context_Id = #tblInputModuleIds.Module_Id

			DELETE File_Attachment_Pages
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type = 8 -- Module   
			INNER JOIN #tblInputModuleIds
				on File_Attachments.Attachment_Context_Id = #tblInputModuleIds.Module_Id


			-- 35.
			INSERT INTO Document_Activity_Pages_Archive 
				 ( Activity_Id,Page_Sequence,Page_Url,Page_Preview_Url,Page_Size,Preview_Size,Updated_On,Archived_On )
			SELECT Document_Activity_Pages.Activity_Id,Page_Sequence,Page_Url,Page_Preview_Url,Page_Size,Preview_Size,Document_Activity_Pages.Updated_On, @now
			FROM Document_Activity_Pages
			INNER JOIN #tblModuleActivities
				on Document_Activity_Pages.Activity_Id = #tblModuleActivities.Activity_Id

			DELETE Document_Activity_Pages
			FROM Document_Activity_Pages
			INNER JOIN #tblModuleActivities
				on Document_Activity_Pages.Activity_Id = #tblModuleActivities.Activity_Id

			-- 36.
			INSERT INTO Document_Activity_Details_Archive 
				 ( Activity_Id,Original_File_Url,File_Extn,Created_By,Updated_On,Is_Downloadable,Archived_On )
			SELECT Document_Activity_Details.Activity_Id,Original_File_Url,File_Extn,Created_By,Updated_On,Is_Downloadable, @now
			FROM Document_Activity_Details
			INNER JOIN #tblModuleActivities
				on Document_Activity_Details.Activity_Id = #tblModuleActivities.Activity_Id

			DELETE Document_Activity_Details
			FROM Document_Activity_Details
			INNER JOIN #tblModuleActivities
				on Document_Activity_Details.Activity_Id = #tblModuleActivities.Activity_Id

			-- 37.
			INSERT INTO FlashCard_Page_Items_Archive 
				 ( FlashCard_Activity_Id,FlashCard_Page_Id,FlashCard_Page_Item_Id,Item_Sequence,Item_Content,Updated_On,Item_Type,Item_Media_Resource,Archived_On)
			SELECT FlashCard_Activity_Id,FlashCard_Page_Id,FlashCard_Page_Item_Id,Item_Sequence,Item_Content,Updated_On,Item_Type,Item_Media_Resource, @now
			FROM FlashCard_Page_Items
			INNER JOIN #tblModuleActivities
				on FlashCard_Page_Items.FlashCard_Activity_Id = #tblModuleActivities.Activity_Id

			DELETE FlashCard_Page_Items
			FROM FlashCard_Page_Items
			INNER JOIN #tblModuleActivities
				on FlashCard_Page_Items.FlashCard_Activity_Id = #tblModuleActivities.Activity_Id

			-- 38.
			INSERT INTO FlashCard_Activity_Pages_Archive 
				 (FlashCard_Activity_Id,FlashCard_Page_Id,Page_Sequence,Page_MetaData,Updated_On,Archived_On)
			SELECT FlashCard_Activity_Id,FlashCard_Page_Id,Page_Sequence,Page_MetaData,Updated_On, @now
			FROM FlashCard_Activity_Pages
			INNER JOIN #tblModuleActivities
				on FlashCard_Activity_Pages.FlashCard_Activity_Id = #tblModuleActivities.Activity_Id

			DELETE Activity_View_Log
			FROM FlashCard_Activity_Pages
			INNER JOIN #tblModuleActivities
				on FlashCard_Activity_Pages.FlashCard_Activity_Id = #tblModuleActivities.Activity_Id

			
			-- 39.
			INSERT INTO Activity_View_Log_Archive 
				 (Activity_Id,User_Id,Allowed_View_Count,Updated_On,Archived_On)
			SELECT Activity_View_Log.Activity_Id,User_Id,Allowed_View_Count,Updated_On, @now
			FROM Activity_View_Log
			INNER JOIN #tblModuleActivities
				on Activity_View_Log.Activity_Id = #tblModuleActivities.Activity_Id

			DELETE Activity_View_Log
			FROM Activity_View_Log
			INNER JOIN #tblModuleActivities
				on Activity_View_Log.Activity_Id = #tblModuleActivities.Activity_Id

			-- 40.
				INSERT INTO Assignments_Archive 
				 (Assignment_Id,Created_By,Grading_Settings,Response_Settings,Assignment_Due_Date,Updated_On,Assignment_Status,Archived_On)
			SELECT Assignment_Id,Created_By,Grading_Settings,Response_Settings,Assignment_Due_Date,Updated_On,Assignment_Status, @now
			FROM Assignments
			INNER JOIN #tblModuleActivities
				on Assignments.Assignment_Id = #tblModuleActivities.Activity_Id

			DELETE Assignments
			FROM Assignments
			INNER JOIN #tblModuleActivities
				on Assignments.Assignment_Id = #tblModuleActivities.Activity_Id

			-- 41.
			INSERT INTO Quiz_Question_Objects_Archive (Quiz_Id,Question_No,Question_Type,Difficulty_Level,Question_Ser_String,Updated_On,Section_Name,Answer_Explanation,Archived_On)
			SELECT Quiz_Id,Question_No,Question_Type,Difficulty_Level,Question_Ser_String,Updated_On,Section_Name,Answer_Explanation, @now
			FROM Quiz_Question_Objects
			INNER JOIN #tblModuleActivities
				on Quiz_Question_Objects.Quiz_ID = #tblModuleActivities.Activity_Id

			DELETE Quiz_Question_Objects
			FROM Quiz_Question_Objects
			INNER JOIN #tblModuleActivities
				on Quiz_Question_Objects.Quiz_ID = #tblModuleActivities.Activity_Id
			
			-- 42.
			INSERT INTO Quizzes_Archive (Quiz_ID,Quiz_Status,Quiz_Type,Quiz_Time_Limit,Quiz_Author,Quiz_Created_On,Quiz_Launched_On,Is_Revealed,Is_Published,Questions_Count,Quiz_Metadata,Updated_On,Archived_On)
			SELECT Quiz_ID,Quiz_Status,Quiz_Type,Quiz_Time_Limit,Quiz_Author,Quiz_Created_On,Quiz_Launched_On,Is_Revealed,Is_Published,Questions_Count,Quiz_Metadata,Updated_On, @now
			FROM Quizzes
			INNER JOIN #tblModuleActivities
				on Quizzes.Quiz_ID = #tblModuleActivities.Activity_Id

			DELETE Quizzes
			FROM Quizzes
			INNER JOIN #tblModuleActivities
				on Quizzes.Quiz_ID = #tblModuleActivities.Activity_Id
			
			-- 43.
			INSERT INTO Module_Activities_Mapping_Archive (Module_ID,Activity_ID,Activity_Order,Updated_On,Mapping_Type,Mapping_Meta_Data,Archived_On)
			SELECT Module_Activities_Mapping.Module_ID,Activity_ID,Activity_Order,Updated_On,Mapping_Type,Mapping_Meta_Data, @now
			FROM Module_Activities_Mapping
			INNER JOIN #tblInputModuleIds
				on Module_Activities_Mapping.Module_ID = #tblInputModuleIds.Module_Id

			DELETE Module_Activities_Mapping
			FROM Module_Activities_Mapping
			INNER JOIN #tblInputModuleIds
				on Module_Activities_Mapping.Module_ID = #tblInputModuleIds.Module_Id

			-- 44.
			INSERT INTO Activity_View_Log_Archive 
				 ( Activity_Id,User_Id,Allowed_View_Count,Updated_On,Archived_On )
			SELECT Activity_View_Log.Activity_Id,User_Id,Allowed_View_Count,Updated_On, @now
			FROM Activity_View_Log
			INNER JOIN #tblModuleActivities
				on Activity_View_Log.Activity_Id = #tblModuleActivities.Activity_Id

			DELETE Activity_View_Log
			FROM Activity_View_Log
			INNER JOIN #tblModuleActivities
				on Activity_View_Log.Activity_Id = #tblModuleActivities.Activity_Id

			-- 45.
			INSERT INTO Activities_Archive 
				 (Activity_Type_ID,Activity_ID,Activity_Name,Activity_Meta_Information,Activity_Volume,Updated_On,Is_Mandatory,Is_Valid,Estimated_Duration,Is_Downloadable,Archived_On)
			SELECT Activities.Activity_Type_ID,Activities.Activity_ID,Activity_Name,Activity_Meta_Information,Activity_Volume,Updated_On,Is_Mandatory,Is_Valid,Estimated_Duration,Is_Downloadable, @now
			FROM Activities
			INNER JOIN #tblModuleActivities
				on Activities.Activity_Id = #tblModuleActivities.Activity_Id

			DELETE Activities
			FROM Activities
			INNER JOIN #tblModuleActivities
				on Activities.Activity_Id = #tblModuleActivities.Activity_Id
			
			-- 46.
			INSERT INTO Modules_Archive 
				 (Skill_ID,Topic_ID,Module_ID,Module_Type,Module_Est_Time,Module_Activity_Count,Module_Author,Module_Name,Module_Description,Module_LessonId,Module_State,Module_Metadata,Module_Publish_Date,Module_Completion_Days,Module_Auto_Publish,Updated_On,Module_Due_Date,Module_Image_URL,Allow_Self_Enrollment,Target_Competency_Level,Average_Rating,Search_Keywords,Search_Priority,Module_Order,Provider_Meeting_Id,All_Skill_Ids,Archived_On,Archived_By)
			SELECT Skill_ID,Topic_ID,Modules.Module_id,Module_Type,Module_Est_Time,Module_Activity_Count,Module_Author,Module_Name,Module_Description,Module_LessonId,Module_State,Module_Metadata,Module_Publish_Date,Module_Completion_Days,Module_Auto_Publish,Updated_On,Module_Due_Date,Module_Image_URL,Allow_Self_Enrollment,Target_Competency_Level,Average_Rating,Search_Keywords,Search_Priority,Module_Order,Provider_Meeting_Id,All_Skill_Ids, @now,@adminUserId
			FROM Modules
			INNER JOIN #tblInputModuleIds
				on Modules.Module_id = #tblInputModuleIds.Module_id

			DELETE Modules
			FROM Modules
			INNER JOIN #tblInputModuleIds
				on Modules.Module_id = #tblInputModuleIds.Module_id

		-- Leaderboard log --

		INSERT INTO Leaderboard_Log_Archive
		(User_Id,Event_Identifier,Event_Date,Event_Entity_Id,Points_Earned,Points_MetaData,Updated_On,Skill_Id,Archived_On)
		SELECT Leaderboard_Log.User_Id,Event_Identifier,Event_Date,Event_Entity_Id,Points_Earned,Points_MetaData,Updated_On,Skill_Id,@now from Leaderboard_Log
			JOIN #tblModuleAudiences on Leaderboard_Log.User_Id = #tblModuleAudiences.User_Id
			AND Leaderboard_Log.Event_Entity_Id = #tblModuleAudiences.Module_Id
			WHERE Leaderboard_Log.Event_Identifier IN ('onSelfPacedModuleCompleted','onearlySelfPacedModuleCompletion','onClassroomModuleCompletion','externalClassroomModuleCompletion','onClassroomSurveySubmitted','onSelfPacedModuleSurveySubmitted')

			UNION ALL

			SELECT Leaderboard_Log.User_Id,Event_Identifier,Event_Date,Event_Entity_Id,Points_Earned,Points_MetaData,Updated_On,Skill_Id,@now
			 from Leaderboard_Log
			JOIN #tblModuleAudiences on Leaderboard_Log.User_Id = #tblModuleAudiences.User_Id
			INNER JOIN #tblModuleActivities on Leaderboard_Log.Event_Entity_Id = #tblModuleAudiences.Module_Id
			WHERE Leaderboard_Log.Event_Identifier IN 
			('onDocumentActivityCompleted','onAssignmentActivityCompleted',
                                    'onQuizActivityPassCompleted','onQuizActivityFailCompleted',
                                    'onWebLinkActivityCompleted','onVideoActivityCompleted',
                                    'onInteractiveActivityCompleted','onYouTubeActivityCompleted',
                                    'onFlashCardActivityCompleted','onSelfPacedModuleActivityCompleted')


		INSERT INTO #tblLeaderboardPoints
			SELECT Leaderboard_Log.User_Id,Points_Earned from Leaderboard_Log
			JOIN #tblModuleAudiences on Leaderboard_Log.User_Id = #tblModuleAudiences.User_Id
			AND Leaderboard_Log.Event_Entity_Id = #tblModuleAudiences.Module_Id
			WHERE Leaderboard_Log.Event_Identifier IN ('onSelfPacedModuleCompleted','onearlySelfPacedModuleCompletion','onClassroomModuleCompletion','externalClassroomModuleCompletion','onClassroomSurveySubmitted','onSelfPacedModuleSurveySubmitted')

			UNION ALL

			SELECT Leaderboard_Log.User_Id,Points_Earned from Leaderboard_Log
			JOIN #tblModuleAudiences on Leaderboard_Log.User_Id = #tblModuleAudiences.User_Id
			INNER JOIN #tblModuleActivities on Leaderboard_Log.Event_Entity_Id = #tblModuleAudiences.Module_Id
			WHERE Leaderboard_Log.Event_Identifier IN 
			('onDocumentActivityCompleted','onAssignmentActivityCompleted',
                                    'onQuizActivityPassCompleted','onQuizActivityFailCompleted',
                                    'onWebLinkActivityCompleted','onVideoActivityCompleted',
                                    'onInteractiveActivityCompleted','onYouTubeActivityCompleted',
                                    'onFlashCardActivityCompleted','onSelfPacedModuleActivityCompleted')

		DELETE Leaderboard_Log from Leaderboard_Log
			JOIN #tblModuleAudiences on Leaderboard_Log.User_Id = #tblModuleAudiences.User_Id
			AND Leaderboard_Log.Event_Entity_Id = #tblModuleAudiences.Module_Id
			WHERE Leaderboard_Log.Event_Identifier IN ('onSelfPacedModuleCompleted','onearlySelfPacedModuleCompletion','onClassroomModuleCompletion','externalClassroomModuleCompletion','onClassroomSurveySubmitted','onSelfPacedModuleSurveySubmitted')

		DELETE Leaderboard_Log from Leaderboard_Log
			JOIN #tblModuleAudiences on Leaderboard_Log.User_Id = #tblModuleAudiences.User_Id
			INNER JOIN #tblModuleActivities on Leaderboard_Log.Event_Entity_Id = #tblModuleActivities.Activity_Id
			WHERE Leaderboard_Log.Event_Identifier IN 
			('onDocumentActivityCompleted','onAssignmentActivityCompleted',
                                    'onQuizActivityPassCompleted','onQuizActivityFailCompleted',
                                    'onWebLinkActivityCompleted','onVideoActivityCompleted',
                                    'onInteractiveActivityCompleted','onYouTubeActivityCompleted',
                                    'onFlashCardActivityCompleted','onSelfPacedModuleActivityCompleted')


		Update LL SET LL.Points_Earned = (SELECT SUM(Points) from #tblLeaderboardPoints where User_Id = LL.User_Id),
		Updated_On = GETUTCDATE()
			from Leaderboard_Log LL 
			INNER JOIN #tblLeaderboardPoints on Event_Identifier = 'ArchivedModule'
			AND LL.User_Id = #tblLeaderboardPoints.User_Id
		

		INSERT INTO Leaderboard_Log (User_Id,Event_Identifier,Event_Date,Event_Entity_Id,Points_Earned,Points_MetaData,Updated_On,Skill_Id)
			SELECT #tblLeaderboardPoints.User_Id,'ArchivedModule',GETUTCDATE(),1,SUM(Points),'',GETUTCDATE(),NULL
			FROM #tblLeaderboardPoints
			LEFT JOIN Leaderboard_Log on Event_Identifier = 'ArchivedModule' AND Leaderboard_Log.User_Id = #tblLeaderboardPoints.User_Id
			WHERE Leaderboard_Log.User_Id IS NULL
			group by #tblLeaderboardPoints.User_Id


--- Journey Summary Update ---

CREATE TABLE #tmpJourneySummary
(
	Journey_Id INT,
	User_Id INT,
	Learning_Items_Assigned INT,
	Learning_Items_Completed INT,
	Learning_Items_Count INT,
	Is_Complete INT
)

INSERT INTO #tmpJourneySummary
	SELECT Journey_Id,
	User_Id,
	(SELECT COUNT(1) FROM #tmpJourneyModule
	where journeyId = #journeyDetails.Journey_Id AND User_id = #journeyDetails.User_Id)
	,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyModule where journeyId = #journeyDetails.Journey_Id AND User_id = #journeyDetails.User_Id)
	,(SELECT top 1 moduleCount from #tblJourneyModuleCounts WHERE #tblJourneyModuleCounts.journeyId = #journeyDetails.Journey_Id)
	,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = (SELECT top 1 moduleCount from #tblJourneyModuleCounts WHERE #tblJourneyModuleCounts.journeyId = #journeyDetails.Journey_Id AND User_id = #journeyDetails.User_Id)) THEN 1 ELSE 0 END FROM #tmpJourneyModule)
	FROM #journeyDetails


UPDATE Journey_User_Summary
	SET Is_Complete =  #tmpJourneySummary.Is_Complete,
	Learning_Items_Assigned = ISNULL(#tmpJourneySummary.Learning_Items_Assigned,0),
	Learning_Items_Completed = ISNULL(#tmpJourneySummary.Learning_Items_Completed,0),
	Learning_Items_Count =  ISNULL(#tmpJourneySummary.Learning_Items_Count,0)
	FROM Journey_User_Summary
	JOIN #tmpJourneySummary on Journey_User_Summary.Journey_Id = #tmpJourneySummary.Journey_Id AND Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id



INSERT INTO Journey_User_Summary
(Journey_Id,
	User_Id ,
	Learning_Items_Assigned ,
	Learning_Items_Completed ,
	Learning_Items_Count ,
	Is_Complete )
	SELECT #tmpJourneySummary.Journey_Id,
	#tmpJourneySummary.User_Id ,
	ISNULL(#tmpJourneySummary.Learning_Items_Assigned,0),
	ISNULL(#tmpJourneySummary.Learning_Items_Completed,0) ,
	ISNULL(#tmpJourneySummary.Learning_Items_Count,0) ,
	#tmpJourneySummary.Is_Complete from #tmpJourneySummary
	LEFT JOIN Journey_User_Summary on #tmpJourneySummary.Journey_Id = Journey_User_Summary.Journey_Id
	AND #tmpJourneySummary.User_Id = Journey_User_Summary.User_Id
	WHERE Journey_User_Summary.User_Id IS NULL

----

		IF @@TRANCOUNT > 0
         COMMIT
		
   END TRY

   BEGIN CATCH 
      IF @@TRANCOUNT > 0
         ROLLBACK
	 SELECT @error = ERROR_MESSAGE()


   END CATCH
END
GO
---- End of Script 4


CREATE OR ALTER         PROCEDURE [dbo].[GetDetailedQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@searchText NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@identityResultType INT = 0,
    @assessmentResultType INT = 0
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds
-- DROP TABLE IF EXISTS #tblAllowedUserIds
-- DROP TABLE IF EXISTS #tblFilterQuizUserIds

CREATE TABLE #tblQuizIds
(
	quizId int
);
if (@quizIds IS NOT NULL and LEN(@quizIds) > 0)
BEGIN
	insert into #tblQuizIds
	SELECT value FROM string_split(@quizIds,',');
END

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);


CREATE TABLE #tblFilterQuizUserIds
(
	quizId INT,
	userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct Participant_User_Id from Quiz_Participants
	 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
END

if @isUDFFilterToBeApplied = 1 and (@udfFilterJson is not null or @searchText is not null)
BEGIN
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson, null, null, null, null, @adminUserId, null, null, null, null, null, null, null, null, @searchText, null
SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'
SET @totalUserCount = (select COUNT(Participant_User_Id) from Quiz_Participants 
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblFilteredUserIds on Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_Status = 2)
END

DECLARE @IdentityResultRange AS NVARCHAR(MAX) = ''
DECLARE @AssessmentResultRange AS NVARCHAR(MAX) = ''

IF (@identityResultType = 1)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score >= 0.7 '
	END
ELSE IF (@identityResultType = 2)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score >= 0.5 AND qp.Identity_Result_Score < 0.7 '
	END
ELSE IF (@identityResultType = 3)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score < 0.5 '
	END

IF (@assessmentResultType = 1)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score >= 0 AND lac.Activity_Score <= 30) '
	END
ELSE IF (@assessmentResultType = 2)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score > 30 AND lac.Activity_Score <= 70) '
	END
ELSE IF (@assessmentResultType = 3)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score > 70 AND lac.Activity_Score <= 100) '
	END

IF (@identityResultType != 0 and @assessmentResultType !=0)
BEGIN
	SET @Query = 'insert into #tblFilterQuizUserIds
		select Quiz_ID, Participant_User_Id from Quiz_Participants as qp
		join #tblQuizIds on #tblQuizIds.quizId = qp.Quiz_id
		join Learner_Activity_Completion as lac on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id'
		+ @IdentityResultRange + @AssessmentResultRange
		EXEC(@Query)
END
SET @Query =
N'
insert into #tblUserDetails
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status
from Users
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants 
JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
)'+@FilterQuery+'
'
+
case when @isPaginated = 1
then
'
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
'
else '' end
+
''
EXEC(@Query)

SET @Query = 
N'
select 
us.user_id as userId,
us.First_Name + us.Last_Name as fullName,
us.First_Name as firstName ,
us.Last_Name as lastName ,
us.user_name as userName,
us.User_Status as userStatus,
us.Email,
qp.Updated_On as completionDate,
qp.Timespent as timeSpent,
qp.Identity_Result_Score as identityResultScore,
qp.Identity_Result as identityResult,
u.First_Name + u.Last_Name as identityFullName,
qp.Identity_Updated_On as identityUpdatedOn,
qp.Modified_Result as modifiedResult,
qsv.CorrectCount as correctQuestionCount,
qsv.UserScore as score,
qsv.UserScorePercentage as scorePercentage,
qsv.QuestionTotalScore as totalScore,
qsv.Result as status,
qsv.QuestionCount as totalQuestionCount,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
CASE WHEN qsv.AttemptNumber = 0
THEN
(
select top 1 Number from 
Numbers_View
left join Quiz_Participants_Past_Attempts on Number = Quiz_Participants_Past_Attempts.Attempt_Number and quiz_id = #tblQuizIds.quizId  and Participant_User_Id = us.user_id 
JOIN #tblAllowedUserIds on Participant_User_Id = #tblAllowedUserIds.userId
where Attempt_Number is null 
) ELSE
qsv.AttemptNumber
END as attemptCount,'
+
case when @fetchParticipantAnswers = 1
then
'(
select
Question_No as questionNo,
is_Correct as isCorrect, 
JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
from
Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
FOR JSON PATH
) as quizAnswerDetails,'
else '' end
+ @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_Attempts_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join 
(
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,0 as Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants
	' +IIF(@identityResultType != 0 and @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants.Participant_User_Id', '')+ '
	UNION
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants_Past_Attempts
	' +IIF(@identityResultType != 0 and @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants_Past_Attempts.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants_Past_Attempts.Participant_User_Id', '')+ '
) as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID and qsv.AttemptNumber = qp.Attempt_Number
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
where qp.Participant_Status = 2 
order by us.user_name,attemptCount
'
EXEC(@Query)
END

GO
---- End of Script 5


CREATE OR ALTER         PROCEDURE [dbo].[GetDetailedQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@searchText NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@identityResultType INT = 0,
    @assessmentResultType INT = 0
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds
-- DROP TABLE IF EXISTS #tblAllowedUserIds
-- DROP TABLE IF EXISTS #tblFilterQuizUserIds

CREATE TABLE #tblQuizIds
(
	quizId int
);
if (@quizIds IS NOT NULL and LEN(@quizIds) > 0)
BEGIN
	insert into #tblQuizIds
	SELECT value FROM string_split(@quizIds,',');
END

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);


CREATE TABLE #tblFilterQuizUserIds
(
	quizId INT,
	userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct Participant_User_Id from Quiz_Participants
	 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
END

if @isUDFFilterToBeApplied = 1 and (@udfFilterJson is not null or @searchText is not null)
BEGIN
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson, null, null, null, null, @adminUserId, null, null, null, null, null, null, null, null, @searchText, null
SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'
SET @totalUserCount = (select COUNT(Participant_User_Id) from Quiz_Participants 
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblFilteredUserIds on Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_Status = 2)
END

DECLARE @IdentityResultRange AS NVARCHAR(MAX) = ''
DECLARE @AssessmentResultRange AS NVARCHAR(MAX) = ''

IF (@identityResultType = 1)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score >= 0.7 '
	END
ELSE IF (@identityResultType = 2)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score >= 0.5 AND qp.Identity_Result_Score < 0.7 '
	END
ELSE IF (@identityResultType = 3)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score < 0.5 '
	END

IF (@assessmentResultType = 1)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score >= 0 AND lac.Activity_Score <= 30) '
	END
ELSE IF (@assessmentResultType = 2)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score > 30 AND lac.Activity_Score <= 70) '
	END
ELSE IF (@assessmentResultType = 3)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score > 70 AND lac.Activity_Score <= 100) '
	END

IF (@identityResultType != 0 and @assessmentResultType !=0)
BEGIN
	SET @Query = 'insert into #tblFilterQuizUserIds
		select Quiz_ID, Participant_User_Id from Quiz_Participants as qp
		join #tblQuizIds on #tblQuizIds.quizId = qp.Quiz_id
		join Learner_Activity_Completion as lac on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id'
		+ @IdentityResultRange + @AssessmentResultRange
		EXEC(@Query)
END
SET @Query =
N'
insert into #tblUserDetails
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status
from Users
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants 
JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
)'+@FilterQuery+'
'
+
case when @isPaginated = 1
then
'
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
'
else '' end
+
''
EXEC(@Query)

SET @Query = 
N'
select 
us.user_id as userId,
us.First_Name + us.Last_Name as fullName,
us.First_Name as firstName ,
us.Last_Name as lastName ,
us.user_name as userName,
us.User_Status as userStatus,
us.Email,
qp.Updated_On as completionDate,
qp.Timespent as timeSpent,
qp.Identity_Result_Score as identityResultScore,
qp.Identity_Result as identityResult,
u.First_Name + u.Last_Name as identityFullName,
qp.Identity_Updated_On as identityUpdatedOn,
qp.Modified_Result as modifiedResult,
qsv.CorrectCount as correctQuestionCount,
qsv.UserScore as score,
qsv.UserScorePercentage as scorePercentage,
qsv.QuestionTotalScore as totalScore,
qsv.Result as status,
qsv.QuestionCount as totalQuestionCount,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
CASE WHEN qsv.AttemptNumber = 0
THEN
(
select top 1 Number from 
Numbers_View
left join Quiz_Participants_Past_Attempts on Number = Quiz_Participants_Past_Attempts.Attempt_Number and quiz_id = #tblQuizIds.quizId  and Participant_User_Id = us.user_id 
JOIN #tblAllowedUserIds on Participant_User_Id = #tblAllowedUserIds.userId
where Attempt_Number is null 
) ELSE
qsv.AttemptNumber
END as attemptCount,'
+
case when @fetchParticipantAnswers = 1
then
'(
select
Question_No as questionNo,
is_Correct as isCorrect, 
JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
from
Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
FOR JSON PATH
) as quizAnswerDetails,'
else '' end
+ @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_Attempts_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join 
(
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,0 as Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants
	' +IIF(@identityResultType != 0 and @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants.Participant_User_Id', '')+ '
	UNION
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants_Past_Attempts
	' +IIF(@identityResultType != 0 and @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants_Past_Attempts.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants_Past_Attempts.Participant_User_Id', '')+ '
) as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID and qsv.AttemptNumber = qp.Attempt_Number
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
where qp.Participant_Status = 2 
order by us.user_name,attemptCount
'
EXEC(@Query)
END

GO
---- End of Script 6


IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 79)
BEGIN
INSERT INTO Constants_Email_Types VALUES(79,'Reminder for {term_journey_1} Completion',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/JourneyReminderNotification.html',
'journeyTerminology,journeysTerminology,learnerName,journeyName,journeyStartDate,journeyCompletionPercent,moduleTerminology,selfpacedModuleName,courseTypeName,completionStatus',
'{{journeyName}} - Completion Reminder',
'Dear {{learnerName}},<br/><br/>',
'<br/><br/><b>Happy learning!</b><br/> Administrator<br/><br/>',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{}',
NULL)
END
GO
---- End of Script 7


CREATE OR ALTER PROCEDURE [dbo].[GetLearnerAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@adminUserId INT,
	@fetchTotalUserCount BIT,
	@moduleType INT,
	@partnerId INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@fetchCompletionDetails BIT,
	@fetchSkillCount BIT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fetchAssesmentResult BIT,
	@fetchParticipationDetails BIT,
	@isReport BIT,
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@journeyId INT = null,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null,
    @includeJourneyNotStartedUsers bit = 0,
	@includeStartAndEndDateForJourney bit = 0,
	@details BIT
AS

BEGIN

-- DROP TABLE IF EXISTS #tblUserSkillDetails
-- DROP TABLE IF EXISTS #tblUserManagerDetails
-- DROP TABLE IF EXISTS #tblEligibleUserIds
-- DROP TABLE IF EXISTS #tblFilteredUserIds
-- DROP TABLE IF EXISTS #tblFilteredModuleIds
-- DROP TABLE IF EXISTS #tblActivityScoresView
-- DROP TABLE IF EXISTS #tblModuleAudienceDetailsByUserId
-- DROP TABLE IF EXISTS #tblModuleParticipationCount
-- DROP TABLE IF EXISTS #tblModuleAssesmentCount
-- DROP TABLE IF EXISTS #tblModuleAssesmentDetail
-- DROP TABLE IF EXISTS #tblModuleAssesmentResult
-- DROP TABLE IF EXISTS #tblUserAssesmentCount
-- DROP TABLE IF EXISTS #tblPaginatedUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @ModuleAudienceDetailsByUserIdQuery NVARCHAR(MAX)
DECLARE @UserSkillDetailsQuery NVARCHAR(MAX)
DECLARE @ModuleParticipationCountQuery NVARCHAR(MAX)
DECLARE @ModuleUserAssesmentCountQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentDetailQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentResultQuery NVARCHAR(MAX)
DECLARE @offSetQuery NVARCHAR(MAX)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)

declare @moduleAudienceFilter NVARCHAR(MAX)
DECLARE @journeyTypeQuery NVARCHAR(MAX)
DECLARE @journeyFilter NVARCHAR(MAX)

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
END

CREATE TABLE #tblUserSkillDetails
(
User_Id INT,
TotalCount INT,
SkillCount INT
)


CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)

CREATE TABLE #tblEligibleUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblEligibleUserIds ON #tblEligibleUserIds (User_Id);

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId)

CREATE TABLE #tblModuleAudienceDetailsByUserId
(
User_Id INT,
TotalCount INT,
ModuleCount INT,
CompletionCount INT,
AvgCompletionPercentage DECIMAL(18,2),
CompletionRatio  DECIMAL(18,2),
)

CREATE TABLE #tblModuleAssesmentCount
(
Module_Id INT,
AssesmentCount INT
)

CREATE TABLE #tblUserAssesmentCount
(
User_Id INT,
TotalCount INT,
AssesmentCount INT
)

CREATE TABLE #tblModuleParticipationCount
(
User_Id INT,
TotalCount INT,
ParticipationCount INT
)

CREATE TABLE #tblModuleAssesmentDetail
(
User_Id INT,
TotalCount INT,
PassCount INT,
AverageScore DECIMAL(18,2)
)

CREATE TABLE #tblModuleAssesmentResult
(
User_Id INT,
TotalCount INT,
AssesmentResult NVARCHAR(MAX)
)

CREATE TABLE #tblPaginatedUserIds
(
	User_Id INT,
	TotalCount INT
)


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

IF @details = 0 and @journeyId is not null
BEGIN
	SET @journeyFilter = 
	case when @isComplete is not null then ' Where Is_Complete = 1'
		 when @inProgress is not null then ' Where Learning_Items_Completed != 0 and Learning_Items_Count > Learning_Items_Completed'
		 when @notStarted is not null then ' Where Learning_Items_Completed = 0'
	else ''
		END

	SET @Query = N'select #tblFilteredUserIds.User_Id as userId from #tblFilteredUserIds 
	inner join Journey_User_Summary on #tblFilteredUserIds.User_Id = Journey_User_Summary.User_Id and Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(30))
	+ @journeyFilter
	EXEC(@Query)
END
ELSE
BEGIN

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		Select p1.User_Id, ' + @ManagerColumnName + ',' + @ManagerColumnUserName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		JOIN
		(select * from
		(
			select 
			Users.User_Id,
			case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
			(
				select top 1 User_Name from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_User_Id
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @ManagerColumnUserName + ')
		) as PivotTable) as p2
		ON p1.User_Id = p2.User_Id
	'
	EXEC(@Query)
END

SET @moduleAudienceFilter =
case when ((@isComplete is not null or @inProgress is not null or @notStarted is not null) and @journeyId is null) or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null and @journeyId is null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null and @journeyId is null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null and @journeyId is null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

SET @ModuleAudienceDetailsByUserIdQuery = N'
select
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Module_Audiences.Module_Id) as ModuleCount'
+
case when @fetchCompletionDetails = 1 then
',
COUNT
(
	DISTINCT
	(
		case when Is_Complete = 1 then Module_Audiences.Module_Id else null end
	)
) as CompletionCount,
AVG(Completion_Percentage) as AvgCompletionPercentage,
AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as CompletionRatio
'
else
',null,null,null'
end
+
' from
Module_Audiences
inner join #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ ' 
group by Module_Audiences.User_Id
'

SET @UserSkillDetailsQuery = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Skill_Users_Mapping.Skill_Id) as SkillCount 
from 
Module_Audiences
inner join #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id 
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
left join Skill_Users_Mapping  on Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Module_Audiences.User_Id = Skill_Users_Mapping .User_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleParticipationCountQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case 
			when Module_Type = 1 and isParticipated = 1 then Module_Audiences.Module_Id
			when  Modules.Module_Type IN (2,3) and Module_Audiences.Completion_Percentage > 0 then Module_Audiences.Module_Id
			when Modules.Module_Type = 4 and Module_Audiences.Is_Complete = 1 then Module_Audiences.Module_Id
			else null
		end
	)
) as ParticipationCount
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
OUTER APPLY ( select TOP 1 cast(1 as bit) as isParticipated from Learner_Activity_Analytics where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = Module_Audiences.User_ID) la 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleUserAssesmentCountQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
SUM(AssesmentCount) as AssesmentCount
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN #tblModuleAssesmentCount on  Module_Audiences.Module_Id = #tblModuleAssesmentCount.Module_Id
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'


SET @ModuleAssesmentDetailQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
	)
) as PassCount,
AVG(UserScorePercentage) as AverageScore
from  Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id 
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences.User_Id = #tblActivityScoresView.UserId
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleAssesmentResultQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or  Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
	MAX(Result)
else
	cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
end as AssesmentResult
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences.User_Id = #tblActivityScoresView.UserId 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

IF @fetchAssesmentDetail = 1 
BEGIN
	insert into #tblModuleAssesmentCount
	select 
	Modules.Module_Id,
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount
	FROM Modules 
	INNER JOIN Module_Activities_Mapping ON Modules.Module_ID = Module_Activities_Mapping.Module_ID 
	INNER JOIN #tblFilteredModuleIds on  Modules.Module_Id = #tblFilteredModuleIds.Module_Id
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
	group by Modules.Module_Id
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END



SET  @orderBy = ISNULL(@orderBy,'UserName') 

IF @orderBy = 'UserName' or @orderBy = 'UserId' or @orderBy = 'Email' or @UdfSummaryColumnName like '%' + @orderBy + '%' or @ManagerColumnName like '%' + @orderBy + '%' or @ManagerColumnUserName like '%' + @orderBy + '%'
BEGIN

		IF @orderBy = 'UserName'
		BEGIN
			SET @orderBy = '(First_Name + '' '' + Last_Name)'
		END
		ELSE IF @orderBy = 'UserId'
		BEGIN
			SET @orderBy = 'User_Name'
		END
		ELSE IF @UdfSummaryColumnName like '%' + @orderBy + '%'
		BEGIN
			SET @orderBy = 
			(
				SELECT case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end FROM Organisation_Meta_Data_Definitions
				where  REPLACE(Field_Name,' ','_') = @orderBy
			)
		END

		SET @journeyFilter = 
		case when @journeyId is not null and @isComplete is not null then '(Journey_User_Summary.Is_Complete = 1)'
			 when @journeyId is not null and @inProgress is not null then '(Journey_User_Summary.Learning_Items_Completed != 0 and Journey_User_Summary.Learning_Items_Count > Journey_User_Summary.Learning_Items_Completed)'
			 when @journeyId is not null and @notStarted is not null then '(Journey_User_Summary.Learning_Items_Completed = 0)'
		else ''
		END

		SET @Query = N'
			INSERT INTO #tblPaginatedUserIds
			select 
			Users.User_Id '
			+ IIF(@fetchTotalUserCount = 1 , ',COUNT(1) OVER() as TotalCount',',null') + '
			from
			Users 
			' + IIF(@UdfSummaryColumnName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
			' + IIF(@ManagerColumnName like '%' + QUOTENAME(@orderBy) + '%' or @ManagerColumnUserName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
			where Users.User_Id in
			(
				select
				#tblFilteredUserIds.User_Id
				from #tblFilteredUserIds
				'+CASE WHEN @includeJourneyNotStartedUsers = 1 THEN
				'left outer join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
				left outer join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id'
				ELSE 'inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
				inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id' END 
				+ 
				IIF(@journeyId is not null and(@isComplete is not null or @inProgress is not null or @notStarted is not null),' join Journey_User_Summary on Journey_User_Summary.User_Id = #tblFilteredUserIds.User_Id and Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(30))+ ' ','')
				+ 
				case when @fromTimePeriod is not null or @toTimePeriod is not null then
				'
				OUTER APPLY
				(
					select
					MAX(Start_Time) as Latest_Activity_On
					from Module_Activities_Mapping
					INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
					where Module_Id = Module_Audiences.Module_Id
				) learnerActivityAnalytics 
				'
				else
				''
				end

				+ ' ' + IIF(@journeyFilter = '', @moduleAudienceFilter, IIF(@moduleAudienceFilter='','where '+ @journeyFilter, @moduleAudienceFilter + ' and ' + @journeyFilter))
				+ '
			)
			order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
			'

			EXEC(@Query)
END

SET @offSetQuery = N'
order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
'

IF 'ModuleCount,CompletionCount,AvgCompletionPercentage,CompletionRatio,SkillCount,ParticipationCount,AssesmentCount,PassCount,AverageScore,AssesmentResult' like '%' + @orderBy + '%'
BEGIN
	DECLARE @offsetFilterQuery NVARCHAR(MAX)
	IF @orderBy = 'ModuleCount' or @orderBy = 'CompletionCount' or @orderBy = 'AvgCompletionPercentage' or @orderBy = 'CompletionRatio'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAudienceDetailsByUserIdQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'SkillCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@UserSkillDetailsQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'ParticipationCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleParticipationCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleUserAssesmentCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'PassCount' or @orderBy = 'AverageScore'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentDetailQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentResult'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentResultQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END


	SET @Query = N'
	INSERT INTO #tblPaginatedUserIds 
	select User_Id,
	TotalCount
	from 
	(
		' + @offsetFilterQuery + @offSetQuery
	+')a'

	EXEC(@Query)
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblPaginatedUserIds  on ActivityScores_View.UserId = #tblPaginatedUserIds.User_Id
END	


SET @Query = N'
insert into #tblModuleAudienceDetailsByUserId'
+ @ModuleAudienceDetailsByUserIdQuery
EXEC(@Query)

IF @fetchSkillCount = 1
BEGIN
	SET @Query = N'
	insert into #tblUserSkillDetails'
	+ @UserSkillDetailsQuery
	EXEC(@Query)
END

IF @fetchParticipationDetails = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleParticipationCount'
	+ @ModuleParticipationCountQuery
	EXEC(@Query)
END



IF @fetchAssesmentDetail = 1 
BEGIN

	SET @Query = N'
	insert into #tblUserAssesmentCount'
	+ @ModuleUserAssesmentCountQuery

	EXEC(@Query)

	SET @Query = N'
	insert into #tblModuleAssesmentDetail'
	+ @ModuleAssesmentDetailQuery

	EXEC(@Query)

END

IF @fetchAssesmentResult = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleAssesmentResult'
	+ @ModuleAssesmentResultQuery

	EXEC(@Query)

END

IF @includeStartAndEndDateForJourney = 1 AND @journeyId IS NOT NULL
BEGIN
	
	DECLARE @journeyModuleCount INT = (Select Count(1) from Journey_modules where journey_id = @journeyId)
	CREATE TABLE #tmpUserJourneyDetails
	(
		userId INT,
		journeyStartDate DATETIME,
		journeyEndDate DATETIME,
		isJourneyCompleted bit
	)

	INSERT INTO #tmpUserJourneyDetails
	SELECT
	tpui.User_Id,
	CAST(SWITCHOFFSET(MIN(ma.Started_On),ISNULL(@timezoneOffsetInMins,330)) AS DATETIME)  as startDate,
	CAST(SWITCHOFFSET(MAX(ma.Completed_On),ISNULL(@timezoneOffsetInMins,330)) AS DATETIME)  as endDate,
	CASE WHEN count(ma.Is_Complete) = @journeyModuleCount THEN 1 ELSE 0 END 
	FROM
	#tblPaginatedUserIds tpui
	INNER JOIN Journey_Users ju ON ju.user_id = tpui.user_id
	INNER JOIN Journey_modules jm on ju.journey_id = jm.journey_id
	LEFT JOIN Module_audiences ma on ju.user_Id = ma.user_id and jm.module_id = ma.module_id
	WHERE ju.journey_Id = @journeyId
	Group By tpui.user_Id 
END


DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

DECLARE @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]')
DECLARE @aliasUserId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserId','[User Id]')
DECLARE @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Name]')
DECLARE @aliasModuleCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleCount','['+@moduleTerminology+' Count]')
DECLARE @aliasSkillCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillCount','['+@skillTerminology+' Count]')
DECLARE @aliasParticipationCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationCount','[Participation Count]')
DECLARE @aliasCompletionCount varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CompletionCount','[Completed '+@moduleTerminology+' Count]')
DECLARE @aliasAvgCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AvgCompletionPercentage','[Avg Completion Percentage]')
DECLARE @aliasCompletionRatio varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionRatio','[Completion Ratio]')
DECLARE @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assesment Count]')
DECLARE @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
DECLARE @aliasPassCountPercent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassPercent','[Pass %]')
DECLARE @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
DECLARE @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
DECLARE @aliasJourneyModulesCount varchar(100) = IIF(ISNULL(@isReport,0) = 0, 'JourneyModulesCount','['+@journeyTerminology+' '+@moduleTerminology+' Count]')
DECLARE @aliasParticipationAvg varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationPercent','[Participation %]')
DECLARE @aliasStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartDate','[Start Date]')
DECLARE @aliasEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EndDate','[End Date]')
DECLARE @aliasJourneyType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'JourneyType','['+@journeyTerminology+' Type]')

IF @journeyId IS NOT NULL
BEGIN 
	DECLARE @journeyAssignmentType INT = (SELECT JSON_VALUE(Journey_MetaData,'$.assignmentType') FROM Learner_Journeys where Journey_Id = @journeyId)
	DECLARE @journeyAssignmentFlow INT = (SELECT JSON_VALUE(Journey_MetaData,'$.assignmentFlow') FROM Learner_Journeys where Journey_Id = @journeyId)
	IF(@journeyAssignmentType = 2)
	BEGIN
		IF(@journeyAssignmentFlow = 1)
		BEGIN
			SET @journeyTypeQuery = ',''Flexible '+@journeyTerminology+''' AS '+@aliasJourneyType
		END
		ELSE 
		BEGIN
			SET @journeyTypeQuery = ',''Rigid '+@journeyTerminology+''' AS '+@aliasJourneyType
		END
	END
	ELSE 
	BEGIN
		SET @journeyTypeQuery = ',''Assign all together'' AS '+@aliasJourneyType
	END
END

DECLARE @journeyModulesCount INT = 0

SET @journeyModulesCount = IIF(@journeyId is not null OR @journeyIds IS NOT NULL , (select count(1) from #tblFilteredModuleIds),0)


SET @Query = N'
SELECT  
' + IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as DbId,','') + '
User_Name as ' + @aliasUserId + ',(First_Name + '' '' + Last_Name) as ' + @aliasUserName + ',Email'
+ IIF(@journeyId is not null , @journeyTypeQuery,'')
+',ISNULL(ModuleCount,0) as ' + @aliasModuleCount 
+ IIF(@fetchTotalUserCount = 1 , ',#tblPaginatedUserIds.TotalCount as ' + @aliasTotalCount ,'') 
+ IIF(@journeyId is not null , ','+CAST(@journeyModulesCount as nvarchar(100))+' as ' + @aliasJourneyModulesCount ,'') 
+ IIF(@fetchSkillCount = 1, ',SkillCount as ' + @aliasSkillCount,'') 
+ IIF(@fetchParticipationDetails = 1 , (IIF(@journeyId IS NOT NULL,',IIF(ISNULL('+CAST(@journeyModulesCount as nvarchar(100))+',0) > 0,(CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ISNULL('+CAST(@journeyModulesCount as nvarchar(100))+',0) AS FLOAT)) * 100) AS DECIMAL(18,2))),0) as '+@aliasParticipationAvg,''))+IIF(@journeyId IS  NULL,',ParticipationCount as ' + @aliasParticipationCount,'') ,'') 
+ IIF(@includeStartAndEndDateForJourney = 1, ',#tmpUserJourneyDetails.journeyStartDate as ' + @aliasStartDate ,'') 
+ IIF(@includeStartAndEndDateForJourney = 1, ',CASE WHEN #tmpUserJourneyDetails.isJourneyCompleted = 1 THEN #tmpUserJourneyDetails.journeyEndDate ELSE null END as ' + @aliasEndDate ,'') 
+

case when @fetchCompletionDetails = 1 then
','+IIF(@journeyId is not null ,('CAST((CAST(ISNULL(CompletionCount,0) AS decimal(18,2))/(select count(1) from #tblFilteredModuleIds)*100) AS decimal(18,2))  as '),'ISNULL(AvgCompletionPercentage,0) as ') + @aliasAvgCompletionPercentage + ',
ISNULL(CompletionCount,0) as ' + @aliasCompletionCount +
CASE WHEN @journeyId IS NOT NULL THEN
''
ELSE 
',ISNULL(CompletionRatio,0) as ' + @aliasCompletionRatio 
END
else
''
end
+
case when @fetchAssesmentDetail = 1 then
',' +
'ISNULL(AssesmentCount,0) as ' + @aliasAssesmentCount +
IIF(@journeyId IS NULL,',ISNULL(PassCount,0) as ' + @aliasPassCount,'') +','+
IIF(@journeyId IS NOT NULL,'CASE WHEN ISNULL(AssesmentCount,0) > 0 THEN CAST((CAST(ISNULL(PassCount,0) AS FLOAT) / CAST(ISNULL(AssesmentCount,0) AS FLOAT)) * 100 AS DECIMAL(18,2)) ELSE 0 END as '+@aliasPassCountPercent+',','')
+'ISNULL(AverageScore,0) as ' + @aliasAverageScore
+ IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,'')
else
''
end
+ IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'')
+ IIF(@ManagerColumnUserName is not null, ',' + @ManagerColumnUserName,'')
+ IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') 
+ ' FROM  #tblPaginatedUserIds
inner join Users on  #tblPaginatedUserIds.User_Id = Users.User_Id
'+CASE WHEN @includeJourneyNotStartedUsers = 1 THEN
'left outer join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id'
ELSE '
inner join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id' END
  + IIF(@fetchSkillCount = 1, 'LEFT JOIN #tblUserSkillDetails on Users.User_Id = #tblUserSkillDetails.User_Id','') + '
' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
' + IIF(@fetchUdfDetails = 1 , 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblUserAssesmentCount ON Users.User_Id = #tblUserAssesmentCount.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblModuleAssesmentDetail ON Users.User_Id = #tblModuleAssesmentDetail.User_Id','') + '
' + IIF(@fetchAssesmentResult = 1 , 'LEFT JOIN #tblModuleAssesmentResult ON Users.User_Id = #tblModuleAssesmentResult.User_Id','') + '
' + IIF(@fetchParticipationDetails = 1 , 'LEFT JOIN #tblModuleParticipationCount ON Users.User_Id = #tblModuleParticipationCount.User_Id','') + '
' + IIF(@includeStartAndEndDateForJourney = 1 , 'INNER JOIN #tmpUserJourneyDetails ON Users.User_Id = #tmpUserJourneyDetails.userId','') + '
'
+
'
order by ' + ISNULL(@orderBy,'UserName') + ' '  + ISNULL(@orderByType,'asc ') + '
'
EXEC(@Query)
END
END

GO
---- End of Script 8


IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'bh-my')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'bh-my', N'Bahasa Malaysia')
END
GO
---- End of Script 9


CREATE OR ALTER PROCEDURE [dbo].[GetLearnerAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@adminUserId INT,
	@fetchTotalUserCount BIT,
	@moduleType INT,
	@partnerId INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@fetchCompletionDetails BIT,
	@fetchSkillCount BIT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fetchAssesmentResult BIT,
	@fetchParticipationDetails BIT,
	@isReport BIT,
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@journeyId INT = null,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null,
    @includeJourneyNotStartedUsers bit = 0,
	@includeStartAndEndDateForJourney bit = 0,
	@details BIT
AS

BEGIN

-- DROP TABLE IF EXISTS #tblUserSkillDetails
-- DROP TABLE IF EXISTS #tblUserManagerDetails
-- DROP TABLE IF EXISTS #tblEligibleUserIds
-- DROP TABLE IF EXISTS #tblFilteredUserIds
-- DROP TABLE IF EXISTS #tblFilteredModuleIds
-- DROP TABLE IF EXISTS #tblActivityScoresView
-- DROP TABLE IF EXISTS #tblModuleAudienceDetailsByUserId
-- DROP TABLE IF EXISTS #tblModuleParticipationCount
-- DROP TABLE IF EXISTS #tblModuleAssesmentCount
-- DROP TABLE IF EXISTS #tblModuleAssesmentDetail
-- DROP TABLE IF EXISTS #tblModuleAssesmentResult
-- DROP TABLE IF EXISTS #tblUserAssesmentCount
-- DROP TABLE IF EXISTS #tblPaginatedUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @ModuleAudienceDetailsByUserIdQuery NVARCHAR(MAX)
DECLARE @UserSkillDetailsQuery NVARCHAR(MAX)
DECLARE @ModuleParticipationCountQuery NVARCHAR(MAX)
DECLARE @ModuleUserAssesmentCountQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentDetailQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentResultQuery NVARCHAR(MAX)
DECLARE @offSetQuery NVARCHAR(MAX)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)

declare @moduleAudienceFilter NVARCHAR(MAX)
DECLARE @journeyTypeQuery NVARCHAR(MAX)
DECLARE @journeyFilter NVARCHAR(MAX)

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
END

CREATE TABLE #tblUserSkillDetails
(
User_Id INT,
TotalCount INT,
SkillCount INT
)


CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)

CREATE TABLE #tblEligibleUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblEligibleUserIds ON #tblEligibleUserIds (User_Id);

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId)

CREATE TABLE #tblModuleAudienceDetailsByUserId
(
User_Id INT,
TotalCount INT,
ModuleCount INT,
CompletionCount INT,
AvgCompletionPercentage DECIMAL(18,2),
CompletionRatio  DECIMAL(18,2),
)

CREATE TABLE #tblModuleAssesmentCount
(
Module_Id INT,
AssesmentCount INT
)

CREATE TABLE #tblUserAssesmentCount
(
User_Id INT,
TotalCount INT,
AssesmentCount INT
)

CREATE TABLE #tblModuleParticipationCount
(
User_Id INT,
TotalCount INT,
ParticipationCount INT
)

CREATE TABLE #tblModuleAssesmentDetail
(
User_Id INT,
TotalCount INT,
PassCount INT,
AverageScore DECIMAL(18,2)
)

CREATE TABLE #tblModuleAssesmentResult
(
User_Id INT,
TotalCount INT,
AssesmentResult NVARCHAR(MAX)
)

CREATE TABLE #tblPaginatedUserIds
(
	User_Id INT,
	TotalCount INT
)


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

IF @details = 0 and @journeyId is not null
BEGIN
	SET @journeyFilter = 
	case when @isComplete is not null then ' Where Is_Complete = 1'
		 when @inProgress is not null then ' Where Learning_Items_Completed != 0 and Learning_Items_Count > Learning_Items_Completed'
		 when @notStarted is not null then ' Where Learning_Items_Completed = 0'
	else ''
		END

	SET @Query = N'select #tblFilteredUserIds.User_Id as userId from #tblFilteredUserIds 
	inner join Journey_User_Summary on #tblFilteredUserIds.User_Id = Journey_User_Summary.User_Id and Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(30))
	+ @journeyFilter
	EXEC(@Query)
END
ELSE
BEGIN

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		Select p1.User_Id, ' + @ManagerColumnName + ',' + @ManagerColumnUserName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		JOIN
		(select * from
		(
			select 
			Users.User_Id,
			case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
			(
				select top 1 User_Name from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_User_Id
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @ManagerColumnUserName + ')
		) as PivotTable) as p2
		ON p1.User_Id = p2.User_Id
	'
	EXEC(@Query)
END

SET @moduleAudienceFilter =
case when ((@isComplete is not null or @inProgress is not null or @notStarted is not null) and @journeyId is null) or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null and @journeyId is null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null and @journeyId is null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null and @journeyId is null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

SET @ModuleAudienceDetailsByUserIdQuery = N'
select
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Module_Audiences.Module_Id) as ModuleCount'
+
case when @fetchCompletionDetails = 1 then
',
COUNT
(
	DISTINCT
	(
		case when Is_Complete = 1 then Module_Audiences.Module_Id else null end
	)
) as CompletionCount,
AVG(Completion_Percentage) as AvgCompletionPercentage,
AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as CompletionRatio
'
else
',null,null,null'
end
+
' from
Module_Audiences
inner join #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ ' 
group by Module_Audiences.User_Id
'

SET @UserSkillDetailsQuery = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Skill_Users_Mapping.Skill_Id) as SkillCount 
from 
Module_Audiences
inner join #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id 
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
left join Skill_Users_Mapping  on Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Module_Audiences.User_Id = Skill_Users_Mapping .User_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleParticipationCountQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case 
			when Module_Type = 1 and isParticipated = 1 then Module_Audiences.Module_Id
			when  Modules.Module_Type IN (2,3) and Module_Audiences.Completion_Percentage > 0 then Module_Audiences.Module_Id
			when Modules.Module_Type = 4 and Module_Audiences.Is_Complete = 1 then Module_Audiences.Module_Id
			else null
		end
	)
) as ParticipationCount
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
OUTER APPLY ( select TOP 1 cast(1 as bit) as isParticipated from Learner_Activity_Analytics where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = Module_Audiences.User_ID) la 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleUserAssesmentCountQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
SUM(AssesmentCount) as AssesmentCount
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN #tblModuleAssesmentCount on  Module_Audiences.Module_Id = #tblModuleAssesmentCount.Module_Id
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'


SET @ModuleAssesmentDetailQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
	)
) as PassCount,
AVG(UserScorePercentage) as AverageScore
from  Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id 
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences.User_Id = #tblActivityScoresView.UserId
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleAssesmentResultQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or  Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
	MAX(Result)
else
	cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
end as AssesmentResult
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences.User_Id = #tblActivityScoresView.UserId 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

IF @fetchAssesmentDetail = 1 
BEGIN
	insert into #tblModuleAssesmentCount
	select 
	Modules.Module_Id,
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount
	FROM Modules 
	INNER JOIN Module_Activities_Mapping ON Modules.Module_ID = Module_Activities_Mapping.Module_ID 
	INNER JOIN #tblFilteredModuleIds on  Modules.Module_Id = #tblFilteredModuleIds.Module_Id
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
	group by Modules.Module_Id
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END



SET  @orderBy = ISNULL(@orderBy,'UserName') 

IF @orderBy = 'UserName' or @orderBy = 'UserId' or @orderBy = 'Email' or @UdfSummaryColumnName like '%' + @orderBy + '%' or @ManagerColumnName like '%' + @orderBy + '%' or @ManagerColumnUserName like '%' + @orderBy + '%'
BEGIN

		IF @orderBy = 'UserName'
		BEGIN
			SET @orderBy = '(First_Name + '' '' + Last_Name)'
		END
		ELSE IF @orderBy = 'UserId'
		BEGIN
			SET @orderBy = 'User_Name'
		END
		ELSE IF @UdfSummaryColumnName like '%' + @orderBy + '%'
		BEGIN
			SET @orderBy = 
			(
				SELECT case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end FROM Organisation_Meta_Data_Definitions
				where  REPLACE(Field_Name,' ','_') = @orderBy
			)
		END

		SET @journeyFilter = 
		case when @journeyId is not null and @isComplete is not null then '(Journey_User_Summary.Is_Complete = 1)'
			 when @journeyId is not null and @inProgress is not null then '(Journey_User_Summary.Learning_Items_Completed != 0 and Journey_User_Summary.Learning_Items_Count > Journey_User_Summary.Learning_Items_Completed)'
			 when @journeyId is not null and @notStarted is not null then '(Journey_User_Summary.Learning_Items_Completed = 0)'
		else ''
		END

		SET @Query = N'
			INSERT INTO #tblPaginatedUserIds
			select 
			Users.User_Id '
			+ IIF(@fetchTotalUserCount = 1 , ',COUNT(1) OVER() as TotalCount',',null') + '
			from
			Users 
			' + IIF(@UdfSummaryColumnName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
			' + IIF(@ManagerColumnName like '%' + QUOTENAME(@orderBy) + '%' or @ManagerColumnUserName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
			where Users.User_Id in
			(
				select
				#tblFilteredUserIds.User_Id
				from #tblFilteredUserIds
				'+CASE WHEN @includeJourneyNotStartedUsers = 1 THEN
				'left outer join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
				left outer join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id'
				ELSE 'inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
				inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id' END 
				+ 
				IIF(@journeyId is not null and(@isComplete is not null or @inProgress is not null or @notStarted is not null),' join Journey_User_Summary on Journey_User_Summary.User_Id = #tblFilteredUserIds.User_Id and Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(30))+ ' ','')
				+ 
				case when @fromTimePeriod is not null or @toTimePeriod is not null then
				'
				OUTER APPLY
				(
					select
					MAX(Start_Time) as Latest_Activity_On
					from Module_Activities_Mapping
					INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
					where Module_Id = Module_Audiences.Module_Id
				) learnerActivityAnalytics 
				'
				else
				''
				end

				+ ' ' + IIF(@journeyFilter = '', @moduleAudienceFilter, IIF(@moduleAudienceFilter='','where '+ @journeyFilter, @moduleAudienceFilter + ' and ' + @journeyFilter))
				+ '
			)
			order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
			'

			EXEC(@Query)
END

SET @offSetQuery = N'
order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
'

IF 'ModuleCount,CompletionCount,AvgCompletionPercentage,CompletionRatio,SkillCount,ParticipationCount,AssesmentCount,PassCount,AverageScore,AssesmentResult' like '%' + @orderBy + '%'
BEGIN
	DECLARE @offsetFilterQuery NVARCHAR(MAX)
	IF @orderBy = 'ModuleCount' or @orderBy = 'CompletionCount' or @orderBy = 'AvgCompletionPercentage' or @orderBy = 'CompletionRatio'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAudienceDetailsByUserIdQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'SkillCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@UserSkillDetailsQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'ParticipationCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleParticipationCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleUserAssesmentCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'PassCount' or @orderBy = 'AverageScore'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentDetailQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentResult'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentResultQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END


	SET @Query = N'
	INSERT INTO #tblPaginatedUserIds 
	select User_Id,
	TotalCount
	from 
	(
		' + @offsetFilterQuery + @offSetQuery
	+')a'

	EXEC(@Query)
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblPaginatedUserIds  on ActivityScores_View.UserId = #tblPaginatedUserIds.User_Id
END	


SET @Query = N'
insert into #tblModuleAudienceDetailsByUserId'
+ @ModuleAudienceDetailsByUserIdQuery
EXEC(@Query)

IF @fetchSkillCount = 1
BEGIN
	SET @Query = N'
	insert into #tblUserSkillDetails'
	+ @UserSkillDetailsQuery
	EXEC(@Query)
END

IF @fetchParticipationDetails = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleParticipationCount'
	+ @ModuleParticipationCountQuery
	EXEC(@Query)
END



IF @fetchAssesmentDetail = 1 
BEGIN

	SET @Query = N'
	insert into #tblUserAssesmentCount'
	+ @ModuleUserAssesmentCountQuery

	EXEC(@Query)

	SET @Query = N'
	insert into #tblModuleAssesmentDetail'
	+ @ModuleAssesmentDetailQuery

	EXEC(@Query)

END

IF @fetchAssesmentResult = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleAssesmentResult'
	+ @ModuleAssesmentResultQuery

	EXEC(@Query)

END

IF @includeStartAndEndDateForJourney = 1 AND @journeyId IS NOT NULL
BEGIN
	
	DECLARE @journeyModuleCount INT = (Select Count(1) from Journey_modules where journey_id = @journeyId)
	CREATE TABLE #tmpUserJourneyDetails
	(
		userId INT,
		journeyStartDate DATETIME,
		journeyEndDate DATETIME,
		isJourneyCompleted bit
	)

	INSERT INTO #tmpUserJourneyDetails
	SELECT
	tpui.User_Id,
	CAST(SWITCHOFFSET(MIN(ma.Started_On),ISNULL(@timezoneOffsetInMins,330)) AS DATETIME)  as startDate,
	CAST(SWITCHOFFSET(MAX(ma.Completed_On),ISNULL(@timezoneOffsetInMins,330)) AS DATETIME)  as endDate,
	CASE WHEN count(ma.Is_Complete) = @journeyModuleCount THEN 1 ELSE 0 END 
	FROM
	#tblPaginatedUserIds tpui
	INNER JOIN Journey_Users ju ON ju.user_id = tpui.user_id
	INNER JOIN Journey_modules jm on ju.journey_id = jm.journey_id
	LEFT JOIN Module_audiences ma on ju.user_Id = ma.user_id and jm.module_id = ma.module_id
	WHERE ju.journey_Id = @journeyId
	Group By tpui.user_Id 
END


DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

DECLARE @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]')
DECLARE @aliasUserId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserId','[User Id]')
DECLARE @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Name]')
DECLARE @aliasModuleCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleCount','['+@moduleTerminology+' Count]')
DECLARE @aliasSkillCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillCount','['+@skillTerminology+' Count]')
DECLARE @aliasParticipationCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationCount','[Participation Count]')
DECLARE @aliasCompletionCount varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CompletionCount','[Completed '+@moduleTerminology+' Count]')
DECLARE @aliasAvgCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AvgCompletionPercentage','[Avg Completion Percentage]')
DECLARE @aliasCompletionRatio varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionRatio','[Completion Ratio]')
DECLARE @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assesment Count]')
DECLARE @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
DECLARE @aliasPassCountPercent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassPercent','[Pass %]')
DECLARE @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
DECLARE @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
DECLARE @aliasJourneyModulesCount varchar(100) = IIF(ISNULL(@isReport,0) = 0, 'JourneyModulesCount','['+@journeyTerminology+' '+@moduleTerminology+' Count]')
DECLARE @aliasParticipationAvg varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationPercent','[Participation %]')
DECLARE @aliasStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartDate','[Start Date]')
DECLARE @aliasEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EndDate','[End Date]')
DECLARE @aliasJourneyType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'JourneyType','['+@journeyTerminology+' Type]')

IF @journeyId IS NOT NULL
BEGIN 
	DECLARE @journeyAssignmentType INT = (SELECT JSON_VALUE(Journey_MetaData,'$.assignmentType') FROM Learner_Journeys where Journey_Id = @journeyId)
	DECLARE @journeyAssignmentFlow INT = (SELECT JSON_VALUE(Journey_MetaData,'$.assignmentFlow') FROM Learner_Journeys where Journey_Id = @journeyId)
	IF(@journeyAssignmentType = 2)
	BEGIN
		IF(@journeyAssignmentFlow = 1)
		BEGIN
			SET @journeyTypeQuery = ',''Flexible '+@journeyTerminology+''' AS '+@aliasJourneyType
		END
		ELSE 
		BEGIN
			SET @journeyTypeQuery = ',''Rigid '+@journeyTerminology+''' AS '+@aliasJourneyType
		END
	END
	ELSE 
	BEGIN
		SET @journeyTypeQuery = ',''Assign all together'' AS '+@aliasJourneyType
	END
END

DECLARE @journeyModulesCount INT = 0

SET @journeyModulesCount = IIF(@journeyId is not null OR @journeyIds IS NOT NULL , (select count(1) from #tblFilteredModuleIds),0)


SET @Query = N'
SELECT  
' + IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as DbId,','') + '
User_Name as ' + @aliasUserId + ',(First_Name + '' '' + Last_Name) as ' + @aliasUserName + ',Email'
+ IIF(@journeyId is not null , @journeyTypeQuery,'')
+',ISNULL(ModuleCount,0) as ' + @aliasModuleCount 
+ IIF(@fetchTotalUserCount = 1 , ',#tblPaginatedUserIds.TotalCount as ' + @aliasTotalCount ,'') 
+ IIF(@journeyId is not null , ','+CAST(@journeyModulesCount as nvarchar(100))+' as ' + @aliasJourneyModulesCount ,'') 
+ IIF(@fetchSkillCount = 1, ',SkillCount as ' + @aliasSkillCount,'') 
+ IIF(@fetchParticipationDetails = 1 , (IIF(@journeyId IS NOT NULL,',IIF(ISNULL('+CAST(@journeyModulesCount as nvarchar(100))+',0) > 0,(CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ISNULL('+CAST(@journeyModulesCount as nvarchar(100))+',0) AS FLOAT)) * 100) AS DECIMAL(18,2))),0) as '+@aliasParticipationAvg,''))+IIF(@journeyId IS  NULL,',ParticipationCount as ' + @aliasParticipationCount,'') ,'') 
+ IIF(@includeStartAndEndDateForJourney = 1, ',#tmpUserJourneyDetails.journeyStartDate as ' + @aliasStartDate ,'') 
+ IIF(@includeStartAndEndDateForJourney = 1, ',CASE WHEN #tmpUserJourneyDetails.isJourneyCompleted = 1 THEN #tmpUserJourneyDetails.journeyEndDate ELSE null END as ' + @aliasEndDate ,'') 
+

case when @fetchCompletionDetails = 1 then
','+IIF(@journeyId is not null ,('CAST((CAST(ISNULL(CompletionCount,0) AS decimal(18,2))/(select count(1) from #tblFilteredModuleIds)*100) AS decimal(18,2))  as '),'ISNULL(AvgCompletionPercentage,0) as ') + @aliasAvgCompletionPercentage + ',
ISNULL(CompletionCount,0) as ' + @aliasCompletionCount +
CASE WHEN @journeyId IS NOT NULL THEN
''
ELSE 
',ISNULL(CompletionRatio,0) as ' + @aliasCompletionRatio 
END
else
''
end
+
case when @fetchAssesmentDetail = 1 then
',' +
'ISNULL(AssesmentCount,0) as ' + @aliasAssesmentCount +
IIF(@journeyId IS NULL,',ISNULL(PassCount,0) as ' + @aliasPassCount,'') +','+
IIF(@journeyId IS NOT NULL,'CASE WHEN ISNULL(AssesmentCount,0) > 0 THEN CAST((CAST(ISNULL(PassCount,0) AS FLOAT) / CAST(ISNULL(AssesmentCount,0) AS FLOAT)) * 100 AS DECIMAL(18,2)) ELSE 0 END as '+@aliasPassCountPercent+',','')
+'ISNULL(AverageScore,0) as ' + @aliasAverageScore
+ IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,'')
else
''
end
+ IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'')
+ IIF(@ManagerColumnUserName is not null, ',' + @ManagerColumnUserName,'')
+ IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') 
+ ' FROM  #tblPaginatedUserIds
inner join Users on  #tblPaginatedUserIds.User_Id = Users.User_Id
'+CASE WHEN @includeJourneyNotStartedUsers = 1 THEN
'left outer join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id'
ELSE '
inner join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id' END
  + IIF(@fetchSkillCount = 1, 'LEFT JOIN #tblUserSkillDetails on Users.User_Id = #tblUserSkillDetails.User_Id','') + '
' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
' + IIF(@fetchUdfDetails = 1 , 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblUserAssesmentCount ON Users.User_Id = #tblUserAssesmentCount.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblModuleAssesmentDetail ON Users.User_Id = #tblModuleAssesmentDetail.User_Id','') + '
' + IIF(@fetchAssesmentResult = 1 , 'LEFT JOIN #tblModuleAssesmentResult ON Users.User_Id = #tblModuleAssesmentResult.User_Id','') + '
' + IIF(@fetchParticipationDetails = 1 , 'LEFT JOIN #tblModuleParticipationCount ON Users.User_Id = #tblModuleParticipationCount.User_Id','') + '
' + IIF(@includeStartAndEndDateForJourney = 1 , 'INNER JOIN #tmpUserJourneyDetails ON Users.User_Id = #tmpUserJourneyDetails.userId','') + '
'
+
'
order by ' + ISNULL(@orderBy,'UserName') + ' '  + ISNULL(@orderByType,'asc ') + '
'
EXEC(@Query)
END
END

GO
---- End of Script 10


UPDATE Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.twoFactorAuth',null) where setting_id = 41
GO

IF EXISTS(Select 1 from Application_Settings Where Setting_Id = 41 and JSON_VALUE(Setting_Value,'$.mfaConguration') IS NULL)
BEGIN
PRINT 'Updating new Mfa configuration...';
Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.mfaConfiguration', JSON_QUERY('{"loginFlow":{"enabled":false,"onlyForFirstTime":false,"initialPasswordSetup":0,"availableAdditionalAuthSteps":[]},"forgotPasswordFlow":{"enabled":false,"availableAdditionalAuthSteps":[]}}')) Where Setting_Id = 41
END
GO
---- End of Script 11
