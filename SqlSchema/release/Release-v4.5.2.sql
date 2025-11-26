

;WITH cteDuplicateLeaderboardLogs AS (
SELECT 
    user_Id, 
    event_identifier, 
    Event_Entity_Id, 
    points_earned, 
    skill_Id,
    ROW_NUMBER() OVER (PARTITION BY user_Id, event_identifier, Event_Entity_Id, points_earned, skill_Id ORDER BY user_Id, Event_Entity_Id) AS row_num
FROM leaderboard_log
WHERE Event_identifier <> 'onuserlogin'
) DELETE FROM cteDuplicateLeaderboardLogs WHERE row_num > 1

GO

;WITH cteDuplicateLeaderboardMonthlySummary AS (
SELECT 
    user_Id, 
	Year,
	Month,
    points_earned, 
    Skill_Aggregates,
    ROW_NUMBER() OVER (PARTITION BY user_Id, Year, Month, points_earned, Skill_Aggregates ORDER BY user_Id) AS row_num
FROM Leaderboard_Monthly_Summary
) DELETE FROM cteDuplicateLeaderboardMonthlySummary WHERE row_num > 1

GO


-- sync Leaderboard_monthly_summary table based on Leaderboard_log table
-- since admin leaderboard reports uses these tables for some calculations (avoid data discrepancy) 

DROP TABLE IF EXISTS #tblLeaderboardMonthlySummary

CREATE TABLE #tblLeaderboardMonthlySummary
(
	userId INT,
	year INT,
	month INT,
	points DECIMAL(18,2)
);

INSERT INTO #tblLeaderboardMonthlySummary
SELECT 
    user_Id AS userId,
    YEAR(event_date) AS year,
    MONTH(event_date) AS month, 
    SUM(points_earned) AS points
FROM Leaderboard_Log
GROUP BY user_Id, YEAR(event_date), MONTH(event_date);

UPDATE lm
    SET lm.points_earned = t.points
FROM Leaderboard_Monthly_Summary lm
INNER JOIN #tblLeaderboardMonthlySummary t ON lm.User_Id = t.userId AND lm.Month = t.month AND lm.Year = t.year
WHERE lm.Points_Earned <> t.points;

GO
---- End of Script 1




-------------------OJT_Responses_Histories Table Creation--------------------------------------
GO
IF OBJECT_ID('dbo.OJT_Responses_Histories', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_Responses_Histories](
		[OJT_Id] INT NOT NULL,
		[Attempt_Number] INT NOT NULL,
		[Evaluation_Response_Id] [bigint] NOT NULL,
		[Evaluation_Id] [int] NULL,
		[Evaluation_Run_Id] [int] NULL,
		[Evaluator_User_Id] [int] NULL,
		[Evaluatee_User_Id] [int] NULL,
		[Evaluation_Question_Id] [int] NULL,
		[Points] [decimal](18, 5) NULL,
		[Yes_Or_No] [bit] NULL,
		[Choice] [nvarchar](max) NULL,
		[Response_Text] [nvarchar](max) NULL,
		[Updated_On] [datetime] NOT NULL DEFAULT (GETUTCDATE())
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO


ALTER TABLE [dbo].[OJT_Responses_Histories]  WITH CHECK ADD FOREIGN KEY([Evaluation_Run_Id])
REFERENCES [dbo].[Evaluation_Runs] ([Evaluation_Run_Id])


ALTER TABLE [dbo].[OJT_Responses_Histories]  WITH CHECK ADD FOREIGN KEY([Evaluator_User_Id])
REFERENCES [dbo].[Users] ([User_Id])


ALTER TABLE [dbo].[OJT_Responses_Histories]  WITH CHECK ADD FOREIGN KEY([Evaluatee_User_Id])
REFERENCES [dbo].[Users] ([User_Id])


ALTER TABLE [dbo].[OJT_Responses_Histories]  WITH CHECK ADD FOREIGN KEY([Evaluation_Id])
REFERENCES [dbo].[Evaluations] ([Evaluation_Id])

GO
-------------------OJT_File_Attachment_Histories Table Creation--------------------------------------

GO
IF OBJECT_ID('dbo.OJT_File_Attachment_Histories', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_File_Attachment_Histories](
		[Global_Row_Id] timestamp NOT NULL,
		[OJT_Id] INT NOT NULL,
		[Attachment_Context_Type] [int] NOT NULL,
		[Attachment_Context_Id] [int] NOT NULL,
		[Attachment_Id] [int] NOT NULL PRIMARY KEY,
		[Orginal_File_Url] [nvarchar](500) NOT NULL,
		[File_Extn] [nvarchar](50) NOT NULL,
		[Attachment_MetaData] [nvarchar](max) NULL,
		[Is_Downloadable] [bit] NOT NULL DEFAULT(1),
		[Updated_On] [datetime] NOT NULL DEFAULT(getutcdate()),
		[Uploaded_By] [int] NOT NULL,
		) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END

GO

ALTER TABLE [dbo].[OJT_File_Attachment_Histories]  WITH CHECK ADD  CONSTRAINT [FK_OJT_File_Attachments_Users] FOREIGN KEY([Uploaded_By])
REFERENCES [dbo].[Users] ([User_Id])

GO

---- End of Script 2

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[SelfPacedAudienceBulkReset]
	-- Add the parameters for the stored procedure here
	@userIdsJson NVARCHAR(MAX),
	@moduleId INT,
	@isAutoReset BIT = 0,
	@isUnenrollment BIT = 0,
	@resetType INT = 1,
	@canDeleteCertificate BIT = 1
AS
BEGIN
	DECLARE @now datetime = GETUTCDATE();
	DECLARE @error nvarchar(max) = NULL;
	DECLARE @resetDelayInDays int;
	DECLARE @moduleType int;
	
	SET @resetDelayInDays = (SELECT JSON_VALUE(Module_Metadata, '$.resetDelayInDays') FROM Modules WHERE Module_Id = @moduleId);
	SET @moduleType = (SELECT Module_Type FROM Modules WHERE Module_ID = @moduleId)
	
	CREATE TABLE #tblInputUserIds
	(
	  User_Id INT
	);

	CREATE TABLE #tblModuleActivities
	(
		Activity_Id int,
		Activity_Type_Id int
	);

	CREATE TABLE #blobAssetsToDelete
	(
		Blob_Url nvarchar(1000)
	);

	CREATE TABLE #assignmentIdsToRemoveNotifications
	(
		Assignment_Id int
	);

	CREATE TABLE #surveyResponseTokens
	(
		Token nvarchar(500)
	);

	IF EXISTS(SELECT 1 FROM Modules WHERE Module_ID = @moduleId)
	BEGIN TRY
 
      BEGIN TRANSACTION

			-- users to reset module who exists in module_audience table
			INSERT INTO #tblInputUserIds 
			SELECT DISTINCT value 
			FROM OPENJSON(@userIdsJson,'$')
			INNER JOIN Module_Audiences
				on Module_Audiences.User_Id = value
			WHERE Module_Audiences.Module_ID = @moduleId;

			--Activities of the module
			INSERT INTO #tblModuleActivities
				 ( Activity_Id, Activity_Type_Id )
			SELECT distinct Activities.Activity_Id, Activities.Activity_Type_ID FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID 
			WHERE Module_ID = @moduleId;

			INSERT INTO #assignmentIdsToRemoveNotifications
				( Assignment_Id )
			SELECT distinct #tblModuleActivities.Activity_Id
			FROM #tblModuleActivities
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--Archive Module_Audiences record
			IF @isAutoReset = 1 OR @resetType = 3
			BEGIN
				INSERT INTO Module_Audiences_Archive
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On, Started_On, Last_Accessed_On, Average_Score,Archival_Type )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now, Started_On, Last_Accessed_On, Average_Score, @resetType 
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			END


			--removing module usage entries for users
			--tables to remove records
	
			--1. Participant_Activity_Engagement_Analytics
			INSERT INTO Participant_Activity_Engagement_Analytics_DELETED
				 ( Participant_Id, Participant_Session_Id, Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, Updated_On )
			SELECT Participant_Id, Participant_Session_Id, Participant_Activity_Engagement_Analytics.Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, @now
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Participant_Activity_Engagement_Analytics.Participant_Id = #tblInputUserIds.User_Id

			DELETE Participant_Activity_Engagement_Analytics
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Participant_Activity_Engagement_Analytics.Participant_Id = #tblInputUserIds.User_Id

			--2. Learner_Activity_Completion
			INSERT INTO Learner_Activity_Completion_DELETED
				 ( Activity_Id, User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent, Updated_On )
			SELECT Learner_Activity_Completion.Activity_Id, Learner_Activity_Completion.User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent,  @now
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Completion.User_Id = #tblInputUserIds.User_Id

			DELETE Learner_Activity_Completion
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Completion.User_Id = #tblInputUserIds.User_Id

			--3. Learner_Activity_Analytics
			INSERT INTO Learner_Activity_Analytics_DELETED
				 ( Analytics_Id, User_Id, Activity_Id, Start_Time, End_Time, Meta_Data, Updated_On )
			SELECT Analytics_Id, Learner_Activity_Analytics.User_Id, Learner_Activity_Analytics.Activity_Id, Start_Time, End_Time, Meta_Data,  @now	
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Analytics.User_Id = #tblInputUserIds.User_Id

			DELETE Learner_Activity_Analytics
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Analytics.User_Id = #tblInputUserIds.User_Id

			--4. Learner_Module_Summary
			INSERT INTO Learner_Module_Summary_DELETED
				 ( Module_Id, User_Id, Completed_Activities, Updated_On )
			SELECT Module_Id, Learner_Module_Summary.User_Id, Completed_Activities, @now
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputUserIds on Learner_Module_Summary.User_Id = #tblInputUserIds.User_Id
			WHERE Learner_Module_Summary.Module_Id = @moduleId

			DELETE Learner_Module_Summary
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputUserIds on Learner_Module_Summary.User_Id = #tblInputUserIds.User_Id
			WHERE Learner_Module_Summary.Module_Id = @moduleId

			--5. Quiz_Participants
			INSERT INTO Quiz_Participants_DELETED
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent, Meta_Data )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent, Meta_Data
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--6 Quiz_Participant_Answers
			INSERT INTO Quiz_Participant_Answers_DELETED
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, @now, Participant_Answer_Data
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--7. Quiz_Participants_Past_Attempts 
			INSERT INTO Quiz_Participants_Past_Attempts_DELETED
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent, Attempt_Number )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent, Attempt_Number
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants_Past_Attempts
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ
	
			--8. Quiz_Participant_Answers_Past_Attempts
			INSERT INTO Quiz_Participant_Answers_Past_Attempts_DELETED
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On, Attempt_Number, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, @now, Attempt_Number, Participant_Answer_Data
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers_Past_Attempts
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--9. Question_User_Responses --FLAHSCARD
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds 
				on Question_User_Responses.User_Id = #tblInputUserIds.User_Id
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds 
				on Question_User_Responses.User_Id = #tblInputUserIds.User_Id
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD

			--10. File_Attachment_Pages - ASSIGNMENT
			INSERT INTO #blobAssetsToDelete
				 ( Blob_Url )
			SELECT File_Attachment_Pages.Page_Url 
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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			INSERT INTO File_Attachment_Pages_DELETED 
				 ( Attachment_Id, Page_Sequence, Page_Url, Page_Size, Updated_On )
			SELECT File_Attachment_Pages.Attachment_Id, Page_Sequence, Page_Url, Page_Size, @now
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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			--11. File_Attachments
			INSERT INTO #blobAssetsToDelete
				 ( Blob_Url )
			SELECT File_Attachments.Orginal_File_Url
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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			INSERT INTO File_Attachments_DELETED 
				 ( Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable, Updated_On, Uploaded_By, Uploaded_For )
			SELECT Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable, @now, Uploaded_By, Uploaded_For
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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			--12. Question_User_Responses - ASSIGNMENT
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--13. Assignment_Participants
			INSERT INTO Assignment_Participants_DELETED
				 ( Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On )
			SELECT Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On
			FROM Assignment_Participants
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Assignment_Participants.Participant_User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Assignment_Participants
			FROM Assignment_Participants
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Assignment_Participants.Participant_User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--14. Question_User_Responses - INTERACTIVE_VIDEO
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO

			DELETE Question_User_Responses
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO
			
			--15. User_Preference			
			INSERT INTO User_Preference
				 ( User_Id, User_Preference, Updated_On )
			SELECT #tblInputUserIds.User_Id, CAST('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' + CAST(IsNull(Module_Audiences.Cumulative_Time_Spent, 0) as nvarchar(100)) + ' }' as nvarchar(max)), @now
			FROM #tblInputUserIds
			INNER JOIN Module_Audiences 
				on Module_Audiences.User_Id = #tblInputUserIds.User_Id
				and Module_Audiences.Module_ID = @moduleId
			LEFT JOIN User_Preference 
				on #tblInputUserIds.User_Id = User_Preference.User_Id
			WHERE User_Preference.User_Id is null


			UPDATE User_Preference
				SET User_Preference.User_Preference = IIF(
					ISNULL(ISJSON(User_Preference.User_Preference), 0) = 0,
					CAST('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' + IsNull(Module_Audiences.Cumulative_Time_Spent, 0) + ' }' as nvarchar(max)),
					CAST(JSON_MODIFY(User_Preference.User_Preference, '$.unEnrolledModulesCumulativeTimeSpent', CAST(ISNULL(JSON_VALUE(User_Preference.User_Preference, '$.unEnrolledModulesCumulativeTimeSpent'), 0) AS int) + IsNull(Module_Audiences.Cumulative_Time_Spent, 0)) as nvarchar(max))
				)
			FROM User_Preference
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = User_Preference.User_Id
			INNER JOIN Module_Audiences
				on Module_Audiences.User_Id = #tblInputUserIds.User_Id
				and Module_Audiences.Module_ID = @moduleId

			
			IF @canDeleteCertificate = 1
			BEGIN
				--16. User_Certificates
				INSERT INTO User_Certificates_DELETED
					( User_Certificate_Id, User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, Updated_On, MetaData, Certificate_PDF_Url )
				SELECT User_Certificate_Id, User_Certificates.User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, @now, MetaData, Certificate_PDF_Url
				FROM User_Certificates
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = User_Certificates.User_Id
				WHERE User_Certificates.Certificate_Entity_Id = @moduleId
				AND User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE

				DELETE User_Certificates
				FROM User_Certificates
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = User_Certificates.User_Id
				WHERE User_Certificates.Certificate_Entity_Id = @moduleId
				AND User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE
			END

			--17. Mark Quizzes draft if there are no submissions post delete
			UPDATE Quizzes
			SET Quizzes.Quiz_Status = 1, -- DRAFT
				Quizzes.Is_Published = 0,
				Quizzes.Quiz_Launched_On = NULL
			FROM Quizzes
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Quizzes.Quiz_ID
				and #tblModuleActivities.Activity_Type_Id = 3 -- Activity Id 3 is for QUIZ
			WHERE (
				SELECT COUNT(1) 
				FROM Quiz_Participants
				WHERE Quiz_Participants.Quiz_ID = Quizzes.Quiz_ID
				AND Quiz_Participants.Participant_Status = 2 -- Participant_Status 2 is for SUBMITTED
			) = 0

			--18. Mark Assignment draft if there are no submissions post delete
			UPDATE Assignments
			SET Assignments.Assignment_Status = 1 -- DRAFT
			FROM Assignments
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignments.Assignment_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Id 2 is for ASSIGNMENT
			WHERE (
				SELECT COUNT(1) 
				FROM Assignment_Participants
				WHERE Assignment_Participants.Assignment_Id = Assignments.Assignment_Id
				AND Assignment_Participants.Participant_Status IN (2,4,7) -- Participant_Status 2,4,7 is for SUBMITTED, SUBMITTED_AND_GRADED AND SUBMITTED_AND_GRADED_BY_MANAGER
			) = 0


			--capture response tokens
			INSERT INTO #surveyResponseTokens
			SELECT distinct JSON_VALUE(JSON_VALUE(Audience_Metadata, '$.webhookResponse'), '$.form_response.token')
			FROM Module_Audiences
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Module_Audiences.User_Id
			WHERE Module_Audiences.Module_ID = @moduleId
			AND ISJSON(Audience_Metadata) = 1 
			AND JSON_VALUE(Audience_Metadata, '$.webhookResponse') is not null
			AND ISJSON(JSON_VALUE(Audience_Metadata, '$.webhookResponse')) = 1
			AND JSON_QUERY(JSON_VALUE(Audience_Metadata, '$.webhookResponse'), '$.form_response') is not null

			IF @isUnenrollment <> 1
			BEGIN
			--Update the module_audience table with changed due date
				UPDATE Module_Audiences
				SET Module_Audiences.Is_Complete = 0,
					Module_Audiences.Completed_On = null,
					Module_Audiences.Started_On = null,
					Module_Audiences.Completion_Percentage = 0,
					Module_Audiences.Updated_On = @now,
					Module_Audiences.Cumulative_Time_Spent = 0,
					Module_Audiences.Pass_Percentage = NULL,
					Module_Audiences.Average_Score = NULL,
					Module_Audiences.Completion_Due_Date = IIF(@isAutoReset = 1 and @resetDelayInDays is not null, DATEADD(DAY, @resetDelayInDays, @now), Module_Audiences.Completion_Due_Date),
					Audience_Metadata = (
						CASE WHEN @moduleType = 1 
							THEN JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT))
						ELSE IIF(ISJSON(Audience_Metadata) = 1 and JSON_VALUE(Audience_Metadata, '$.webhookResponse') is not null, JSON_MODIFY(Audience_Metadata, '$.webhookResponse', ''), NULL)
						END
					)
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			END

			IF @isUnenrollment = 1
			BEGIN

				INSERT INTO Module_Audiences_DELETED
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Started_On, Last_Accessed_On, Average_Score )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Started_On, Last_Accessed_On, Average_Score
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			
				DELETE ma from Module_Audiences ma
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = ma.User_Id
				WHERE ma.Module_Id = @moduleId

				DELETE maa from Module_Audiences_Archive maa
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = maa.User_Id
				WHERE maa.Module_Id = @moduleId
			END

		IF @@TRANCOUNT > 0
         COMMIT
		
   END TRY

   BEGIN CATCH 

      IF @@TRANCOUNT > 0
         ROLLBACK
	 SELECT @error = ERROR_MESSAGE()

   END CATCH
   SELECT @error
	SELECT distinct Assignment_Id FROM #assignmentIdsToRemoveNotifications
	SELECT distinct Blob_Url FROM #blobAssetsToDelete
	SELECT distinct Token FROM #surveyResponseTokens
END
GO

--- End of script 5


UPDATE q
SET q.Is_Published = 1
FROM Quizzes q
JOIN Quiz_Participants qp
ON q.Quiz_ID = qp.Quiz_ID
WHERE q.Is_Published = 0 
AND q.quiz_status = 2 
AND qp.Participant_Status = 2;

GO

---- End of script 6
