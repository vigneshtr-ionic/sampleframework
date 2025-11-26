

IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 64)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData, 
 Locale_Settings)
VALUES 
(64,
'A manager-level feedback is assigned to an evaluator',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
'evaluatorName,evaluationName,evaluateeName,evaluationUrl',
'You have been nominated to provide manager-level feedback for {{evaluateeName}}','Dear {{evaluatorName}},<br/><br/>You have a manager-level feedback <b> {{evaluationName}} </b> assigned to you.<br/><br/>Please click on this <a href="{{evaluationUrl}}">link</a>  to provide your feedback now.',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
'{"Email_Type_Description":{"bh-ind":"","th":""}}'
);
END
GO


IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 65)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData, 
 Locale_Settings)
VALUES 
(65,
'A peer-level feedback assigned to an evaluator',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
'evaluatorName,evaluationName,evaluateeName,evaluationUrl',
'You have been nominated to provide peer-level feedback for {{evaluateeName}}','Dear {{evaluatorName}},<br/><br/>You have a peer-level feedback <b> {{evaluationName}} </b> assigned to you.<br/><br/>Please click on this <a href="{{evaluationUrl}}">link</a>  to provide your feedback now.',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
'{"Email_Type_Description":{"bh-ind":"","th":""}}'
);
END
GO


IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 66)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData, 
 Locale_Settings)
VALUES 
(66,
'A reportee-level feedback assigned to an evaluator',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
'evaluatorName,evaluationName,evaluateeName,evaluationUrl',
'You have been nominated to provide reportee-level feedback for {{evaluateeName}}','Dear {{evaluatorName}},<br/><br/>You have a reportee-level feedback <b> {{evaluationName}} </b> assigned to you.<br/><br/>Please click on this <a href="{{evaluationUrl}}">link</a>  to provide your feedback now.',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
'{"Email_Type_Description":{"bh-ind":"","th":""}}'
);
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 67)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData, 
 Locale_Settings)
VALUES 
(67,
'A  self feedback is assigned to an evaluator',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
'evaluatorName,evaluationName,evaluateeName,evaluationUrl',
'You have been chosen to respond to the feedback {{evaluationName}}','Dear {{evaluatorName}},<br/><br/>You have a feedback <b> {{evaluationName}} </b> assigned to you.<br/><br/>Please click on this <a href="{{evaluationUrl}}">link</a>  to provide your feedback now.',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
'{"Email_Type_Description":{"bh-ind":"","th":""}}'
);
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 68)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData, 
 Locale_Settings)
VALUES 
(68,
'A standalone survey is assigned to a user',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
'evaluationName,evaluatorName,evaluationUrl',
'You have been chosen to respond to the survey {{evaluationName}}','Dear {{evaluatorName}},<br/><br/>You have a survey <b> {{evaluationName}} </b> assigned to you.<br/><br/>Please click on this <a href="{{evaluationUrl}}">link</a>  to access the survey.',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
'{"Email_Type_Description":{"bh-ind":"","th":""}}'
);
END
GO


--Since we are using Notification_Type_Id as an identity in .net to fetch the templates we need to insert the Id 
-- manually for templates so enabled the identity column as ON here
SET IDENTITY_INSERT Constants_Notification_Types ON 
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 44)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(44,'ASSIGN_MANAGER_LEVEL_EVALUATION','You have been nominated to provide manager-level feedback for {0}',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 45)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(45,'ASSIGN_PEER_LEVEL_EVALUATION','You have been nominated to provide peer-level feedback  for {0}',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 46)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(46,'ASSIGN_REPORTEE_EVALUATION','You have been nominated to provide reportee-level feedback for {0}',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 47)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(47,'ASSIGN_SELF_EVALUATION','Please provide your self-level 360 degree feedback',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 48)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(48,'ASSIGN_SURVEY','You have been chosen to respond to the survey "{0}"',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO


--Since we are using Notification_Type_Id as an identity in .net to fetch the templates we need to insert the Id 
-- manually for templates so enabled the identity column as ON here
SET IDENTITY_INSERT Constants_Notification_Types ON 
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 44)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(44,'ASSIGN_MANAGER_LEVEL_EVALUATION','You have been nominated to provide manager-level feedback for {0}',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 45)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(45,'ASSIGN_PEER_LEVEL_EVALUATION','You have been nominated to provide peer-level feedback  for {0}',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 46)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(46,'ASSIGN_REPORTEE_EVALUATION','You have been nominated to provide reportee-level feedback for {0}',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 47)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(47,'ASSIGN_SELF_EVALUATION','Please provide your self-level 360 degree feedback',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 48)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(48,'ASSIGN_SURVEY','You have been chosen to respond to the survey "{0}"',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO


CREATE OR ALTER PROCEDURE [dbo].[SelfPacedAudienceBulkReset]
	-- Add the parameters for the stored procedure here
	@userIdsJson NVARCHAR(MAX),
	@moduleId INT,
	@isAutoReset BIT = 0
AS
BEGIN
	DECLARE @now datetime = GETUTCDATE();
	DECLARE @error nvarchar(max) = NULL;
	DECLARE @resetDelayInDays int;
	
	SET @resetDelayInDays = (SELECT JSON_VALUE(Module_Metadata, '$.resetDelayInDays') FROM Modules WHERE Module_Id = @moduleId);
	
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
			IF @isAutoReset = 1
			BEGIN
				INSERT INTO Module_Audiences_Archive
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now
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
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent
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

			--17. Mark Quizzes draft if there are no submissions post delete
			UPDATE Quizzes
			SET Quizzes.Quiz_Status = 1, -- DRAFT
				Quizzes.Is_Published = 0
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
				AND Assignment_Participants.Participant_Status = 2 -- Participant_Status 2 is for SUBMITTED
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

			--Update the module_audience table with changed due date
			UPDATE Module_Audiences
			SET Module_Audiences.Is_Complete = 0,
				Module_Audiences.Completed_On = null,
				Module_Audiences.Completion_Percentage = 0,
				Module_Audiences.Updated_On = @now,
				Module_Audiences.Cumulative_Time_Spent = 0,
				Module_Audiences.Completion_Due_Date = IIF(@isAutoReset = 1 and @resetDelayInDays is not null, DATEADD(DAY, @resetDelayInDays, @now), Module_Audiences.Completion_Due_Date),
				Audience_Metadata = IIF(ISJSON(Audience_Metadata) = 1 and JSON_VALUE(Audience_Metadata, '$.webhookResponse') is not null, JSON_MODIFY(Audience_Metadata, '$.webhookResponse', ''), Audience_Metadata)
			FROM Module_Audiences
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Module_Audiences.User_Id
			WHERE Module_Audiences.Module_ID = @moduleId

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


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForSkillImport]
(
	@userDetailsJson NVARCHAR(MAX),
	@roleDetailsJson NVARCHAR(MAX),
	@adminUserId INT,
	@skillId INT = 0
)
AS
BEGIN

CREATE TABLE #tblUserDetails 
(
  userName varchar(max),
  userEmail varchar(max),
  roleName varchar(max)
);

CREATE TABLE #availableRoles
(
  roleName varchar(max),
  contextId int,
  userCount int
)


INSERT INTO #tblUserDetails (userName,userEmail,roleName)
 SELECT userName,userEmail,roleName from OPENJSON(@userDetailsJson) WITH 
 (
   userName varchar(Max),
   userEmail varchar(max),
   roleName varchar(max)
 )

INSERT INTO #availableRoles (roleName,contextId,userCount)
   SELECT roleName,contextId,userCount from OPENJSON(@roleDetailsJson) WITH
   (
		roleName varchar(max),
		contextId int,
		userCount int
	)


 DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

Select u.user_Id as UserId,User_Name as UserName,First_Name as FirstName,Last_Name as LastName,Email,First_Name+' ' +Last_Name AS userFullName, User_Profile_Links as userProfileLinks,
CASE WHEN sku.User_Id IS NOT NULL 
	THEN
	sku.Skill_User_Role_Name
ELSE
	CASE WHEN EXISTS (Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
		THEN
		(Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
	ELSE
		tbu.roleName
	END
END AS RoleName,	
CASE WHEN sku.User_Id IS NOT NULL 
	THEN
	1 -- User have the rolename
ELSE
	CASE WHEN EXISTS (Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
		THEN
			CASE WHEN (CHARINDEX(cast((Select top 1 contextId from #availableRoles WHERE roleName = tbu.roleName) as varchar(5)),User_Contexts) > 0)
				THEN 2 -- User doesn't have rolename but has context
			ELSE 4 -- No role and Context
		END
	ELSE
		3 -- Input role is not valid
	END
END AS userStatus
from users u
JOIN #tblUserDetails tbu on user_name = tbu.userName 
LEFT JOIN Skill_Users_Mapping sku on u.User_Id = sku.User_Id AND @skillId = sku.Skill_ID AND tbu.roleName = sku.Skill_User_Role_Name 
where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0
AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) 

UNION

Select u.user_Id as UserId,User_Name as UserName,First_Name as FirstName,Last_Name as LastName,Email,First_Name+' ' +Last_Name AS userFullName, User_Profile_Links as userProfileLinks,
CASE WHEN sku.User_Id IS NOT NULL 
	THEN
	sku.Skill_User_Role_Name
ELSE
	CASE WHEN EXISTS (Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
		THEN
		(Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
	ELSE
		tbu.roleName
	END
END AS RoleName,	
CASE WHEN sku.User_Id IS NOT NULL 
	THEN
	1 -- User have the rolename
ELSE
	CASE WHEN EXISTS (Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
		THEN
			CASE WHEN (CHARINDEX(cast((Select top 1 contextId from #availableRoles WHERE roleName = tbu.roleName) as varchar(5)),User_Contexts) > 0)
				THEN 2 -- User doesn't have rolename but has context
			ELSE 4 -- No role and Context
		END
	ELSE
		3 -- Input role is not valid
	END
END AS userStatus
from users u
JOIN #tblUserDetails tbu on (tbu.userEmail IS NOT NULL AND tbu.userEmail != '') AND Email = tbu.userEmail
LEFT JOIN Skill_Users_Mapping sku on u.User_Id = sku.User_Id AND @skillId = sku.Skill_ID AND sku.Skill_User_Role_Name = tbu.roleName
where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0 AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))

END
GO


CREATE OR ALTER  PROCEDURE GetLoginAnalyticsByUser
@startTime DATETIME,
@endTime DATETIME,
@offset INT,
@fetchCount INT,
@isReport BIT,
@fetchTotalCount BIT,
@orderBy NVARCHAR(300),
@orderByType NVARCHAR(300),
@timezoneOffsetInMins INT,
@adminUserId int,
@managerId int,
@managerTypeId int,
@searchText NVARCHAR(150)
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserSessionDetails
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblFilteredUserIds

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @totalCount INT

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserSessionDetails
(
	User_Id INT,
	TimeSpent INT,
	Webcount INT,
	Appcount INT,
	LastLoginTime DATETIME
)

CREATE TABLE #tblUserIds
(
	User_Id INT
)
CREATE TABLE #tblFilteredUserIds
(
	User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds null,@managerId,@managerTypeId,null,null,@adminUserId,null,null,null,null,null,null,null,1,@searchText,null

IF @orderBy is null
	SET @orderBy = 'UserFullName'

IF @orderByType is null
	SET @orderByType = 'asc'

IF @isReport = 1
BEGIN
	SET @fetchCount = null
	SET @orderBy = 'User Name'
	SET @orderByType = 'asc'
	SET @fetchTotalCount = 0
END
IF @fetchTotalCount = 1 and @offset = 0
BEGIN
	SET @totalCount =
	(
		select COUNT(DISTINCT User_Sessions.User_Id) from Users
		inner join User_Sessions on Users.User_Id = User_Sessions.User_Id
		inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Login_Time <= @endTime
	)
END

-- Based on the order by we select the necessary userids and do the whole computation for the selected userIds only. This will avaoid doing all computations for all users.
IF @orderBy not in ('TimeSpent','Webcount','Appcount','LastLoginTime') and  ISNULL(@isReport,0) = 0
BEGIN
	IF @orderBy in ('UserId','UserName','UserFullName','UserStatus')
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select userId from
		(
			select
			distinct Users.User_Id as userId,
			User_Name as UserName,
			CONCAT(First_Name,'' '',Last_Name) as UserFullName,
			case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as UserStatus
			from
			Users
			inner join User_Sessions on Users.User_Id = User_Sessions.User_Id
			inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
			where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'

		EXEC(@Query)
	END
	ELSE
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select User_Id from
		(
			select
			distinct Users.User_Id,
			CONCAT(First_Name,'' '',Last_Name) as UserFullName,
			' + @UdfSummaryColumnName + '
			from
			Users
			inner join User_Sessions on Users.User_Id = User_Sessions.User_Id
			inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
			left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + ',UserFullName
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'
		EXEC(@Query)
	END
END
ELSE IF @orderBy in ('TimeSpent','Webcount','Appcount') and  ISNULL(@isReport,0) = 0
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select User_Id from
	(
		select
		User_Sessions.User_Id,'
		+ IIF(@orderBy = 'TimeSpent','SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)) as TimeSpent','') +
		+ IIF(@orderBy = 'Webcount','COUNT(case when LOWER(Browser_Details) not like ''%disprzapp%'' then 1 else null end) as Webcount','') +
		+ IIF(@orderBy = 'Appcount','COUNT(case when LOWER(Browser_Details) like ''%disprzapp%'' then 1 else null end) as Appcount','') + '
		from
		User_Sessions
		inner join Users on User_Sessions.User_Id = Users.User_Id
		inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
		group by User_Sessions.User_Id
		ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
	EXEC(@Query)
END
ELSE IF @orderBy = 'LastLoginTime'
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select
	User_Sessions.User_Id
	from
	User_Sessions
	inner join Users on User_Sessions.User_Id = Users.User_Id
	inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
	where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
	group by User_Sessions.User_Id
	ORDER BY MAX(Login_Time) '  + ISNULL(@orderByType,'Asc')  + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	'
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblUserIds
	select Users.User_Id from Users
	inner join #tblFilteredUserIds on Users.User_Id = #tblFilteredUserIds.User_Id
END

insert into #tblUserSessionDetails
select
User_Sessions.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
null
from
User_Sessions
inner join #tblUserIds on User_Sessions.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Login_Time <= @endTime
group by User_Sessions.User_Id


update #tblUserSessionDetails set LastLoginTime =
(
	select MAX(Login_Time) from User_Sessions where User_Id = #tblUserSessionDetails.User_Id
)


SET @Query = N'
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as userId,','') + '
CONCAT(First_Name,'' '',Last_Name) as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
User_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userName','[User Id]') + ',
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + IIF(ISNULL(@isReport,0) = 0, 'userStatus','[User Status]') + ',
TimeSpent as ' + IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (in mins)]') + ',
Webcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Webcount','[# Web sign-ins]') + ',
Appcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Appcount','[# App sign-ins]') + ',
CAST(SWITCHOFFSET(LastLoginTime,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as ' + IIF(ISNULL(@isReport,0) = 0, 'LastLoginTime','[Recent Login Date]') + ',
' + @UdfSummaryColumnName + '
from
Users
inner join #tblUserSessionDetails on Users.User_Id = #tblUserSessionDetails.User_Id
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + IIF(@orderBy not in ('userFullName','User Name'), ',userFullName ','')  


EXEC(@Query)

END

GO


/****** Object:  StoredProcedure [dbo].[GetUsersWithCertificates]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

--DIS-3538 Modified Procedure to consider timezoneoffset for valid and issued on
--Start

-- DIS-3940 Added unique number on 10/03/2020

CREATE OR ALTER   PROCEDURE [dbo].[GetUsersWithCertificates]
@offset INT=0,
@limit INT=0,	
@totalCount INT=0 OUTPUT,
@udfFilterCriteria NVARCHAR(MAX) = null,
@certificateTypes NVARCHAR(100)= null,
@issuedBy NVARCHAR(MAX)= null,
@issuedOn NVARCHAR(100)=null,
@validUntil NVARCHAR(1000)=null,
@searchText NVARCHAR(1000)=null,
@emailSearch NVARCHAR(1000)=null,
@userIdSearch NVARCHAR(1000)=null,
@firstNameSearch NVARCHAR(1000)=null,
@lastNameSearch NVARCHAR(1000)=null,
@uniqueIdSearch NVARCHAR(1000)=null,
@timeZoneOffset INT = 0,
@adminUserId INT

AS
BEGIN
	DECLARE @Query nvarchar(max);
	DECLARE @ColumnName AS NVARCHAR(MAX);
	DECLARE @limitAndOffsetString NVARCHAR(1000)='';
	DECLARE @whereClause NVARCHAR(MAX)=' where 1=1 ';
	DECLARE @issuedDateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @validityDateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @issuedDatePeriods table(datePeriod INT);
	DECLARE @dateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @validityDatePeriods table(datePeriod INT);
	declare @certCount INT=0;
	DECLARE @certificateIdsByFilter NVARCHAR(MAX)='';
	DECLARE @currentDateTime DATETIME;

	SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
	--Applicable Filters
	CREATE TABLE #applicableFilters
	(
	FilterSection varchar(1000),
	FilterName varchar(1000),
	FilterValueId int,
	FilterValueString varchar(1000),
	FilterCount int
	);

	INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
	SELECT 'certificateType',
	CASE WHEN uc.Certificate_Type=1 THEN 'Internal' ELSE 'External' END
	,uc.Certificate_Type,COUNT(*)
	FROM User_Certificates as uc GROUP BY uc.Certificate_Type;

	INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueString,FilterCount)
	SELECT DISTINCT 'issuedBy',
	uc.Issuing_Authority,
	uc.Issuing_Authority,
	COUNT(*)
	FROM User_Certificates as uc
	 GROUP BY uc.Issuing_Authority ;



	--Date Filters
	DECLARE @tmpCount INT=0;

	--Issued ON
	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=1 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Yesterday','issuedOn',1,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=0 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Today','issuedOn',2,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=7 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 7 days','issuedOn',4,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=30 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 30 days','issuedOn',5,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=90 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 90 days','issuedOn',6,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=180 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 180 days','issuedOn',7,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 365 days','issuedOn',8,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)>365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('> 365 days ago','issuedOn',9,@tmpCount);
		SET @tmpCount=0;
	END
	-- Issued on ends here
	--Valid Until

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=0 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Today','validUntil',2,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=1 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Tomorrow','validUntil',3,@tmpCount);
		SET @tmpCount=0;
	END
	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=7 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 7 days','validUntil',10,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=30 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 30 days','validUntil',11,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=90 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 90 days','validUntil',12,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=180 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 180 days','validUntil',13,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 365 days','validUntil',14,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('> 365 days','validUntil',15,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEADD(MINUTE,@timeZoneOffset,Valid_Until) IS NULL; 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('No Expiry','validUntil',0,@tmpCount);
		SET @tmpCount=0;
	END
	--Valid until end

	--Applicable Filters End
	IF(@searchText IS NOT NULL AND LEN(@searchText)>0 )
	BEGIN
		DECLARE @searchStr nvarchar(max);
		SET @searchStr='%'+@searchText+'%';
		SET @searchStr = ''''+@searchStr+'''';
		SET @whereClause=@whereClause + ' AND (Users.User_Name LIKE '+(@searchStr)+' OR Users.First_Name LIKE '+@searchStr+' OR Users.Last_Name LIKE '+@searchStr+  ' OR Users.Email LIKE '+@searchStr+' ) ';
	END

	IF(@emailSearch IS NOT NULL AND LEN(@emailSearch)>0)
	BEGIN
		DECLARE @emailStr nvarchar(max);
		SET @emailStr='%'+@emailSearch+'%';
		SET @emailStr = ''''+@emailStr+'''';
		SET @whereClause=@whereClause + ' AND Users.Email LIKE '+(@emailStr)+'';
	END

	IF(@userIdSearch IS NOT NULL AND LEN(@userIdSearch)>0)
	BEGIN
		DECLARE @userIdStr nvarchar(max);
		SET @userIdStr='%'+@userIdSearch+'%';
		SET @userIdStr = ''''+@userIdStr+'''';
		SET @whereClause=@whereClause + ' AND Users.User_Name LIKE '+(@userIdStr)+'';
	END

	IF(@firstNameSearch IS NOT NULL AND LEN(@firstNameSearch)>0)
	BEGIN
		DECLARE @firstNameStr nvarchar(max);
		SET @firstNameStr='%'+@firstNameSearch+'%';
		SET @firstNameStr = ''''+@firstNameStr+'''';
		SET @whereClause=@whereClause + ' AND Users.First_Name LIKE '+(@firstNameStr)+'';
	END

	IF(@lastNameSearch IS NOT NULL AND LEN(@lastNameSearch)>0)
	BEGIN
		DECLARE @lastNameStr nvarchar(max);
		SET @lastNameStr='%'+@lastNameSearch+'%';
		SET @lastNameStr = ''''+@lastNameStr+'''';
		SET @whereClause=@whereClause + ' AND Users.Last_Name LIKE '+(@lastNameStr)+'';
	END

	IF(@uniqueIdSearch IS NOT NULL AND LEN(@uniqueIdSearch)>0)
	BEGIN
		DECLARE @uniqueIdStr nvarchar(max);
		SET @uniqueIdStr = ''''+@uniqueIdSearch+'''';
		SET @whereClause=@whereClause + ' AND (uc.Certificate_Type = 1 AND CONCAT_WS(''-'' ,uc.User_Id, uc.Certificate_Entity_Id , FORMAT(mad.Completed_On,''yyyy-MM-dd'')) = '+(@uniqueIdStr)+')';
	END
	

	CREATE TABLE #tblFilterUserIds(User_Id INT);
	SELECT @ColumnName= ISNULL(@ColumnName + ',','')
       + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + cast(Field_Id as varchar(10)) + ']' as columnName 
	FROM Organisation_Meta_Data_Definitions) AS columnNames

	IF(@limit>0)
	BEGIN
		DECLARE @nextStatement nvarchar(10) ='';
		SET @limitAndOffsetString='OFFSET '+CAST(@offset as nvarchar)+ ' ROWS FETCH NEXT '+CAST(@limit as varchar)+' ROWS ONLY';
	END

	IF @udfFilterCriteria is not null
	BEGIN
		SELECT @Query= ISNULL(@Query + ' INTERSECT ','') 
			   + filterQuery
		FROM (
		select 'select distinct User_Id from User_Meta_Data where Field_Id = ' + fieldId + ' and Field_Value IN ( '''  + REPLACE(cast(fieldValue as nvarchar(1000)),',',''',''') +  '''' +  ') ' as filterQuery from OPENJSON(@udfFilterCriteria)
		WITH 
		(   
			fieldId   NVARCHAR(20)   '$.fieldId',  
			fieldValue  NVARCHAR(20)  '$.fieldValue'
		)
		) AS filters


		SET @Query =
		N'insert into #tblFilterUserIds ' + @Query



		EXEC(@Query)
		SET @whereClause=@whereClause+N' AND Users.User_Id  in ( select User_Id from #tblFilterUserIds) ';
						


	END

	IF(@certificateTypes IS NOT NULL AND LEN(@certificateTypes)>0)
	BEGIN
		SET @whereClause=@whereClause+N' AND uc.Certificate_Type in (' +@certificateTypes+ ')';
	END

	IF(@issuedBy IS NOT NULL AND LEN(@issuedBy)>0)
	BEGIN
		DECLARE @issuedByStr nvarchar(max);
		set @issuedByStr = ''''+replace(@issuedBy,',',''',''')+'''';
		SET @whereClause=@whereClause+N' AND uc.Issuing_Authority in (' + @issuedByStr +')';
	END
	IF(@issuedOn IS NOT NULL AND LEN(@issuedOn)>0)
	BEGIN
		insert into @issuedDatePeriods SELECT Item FROM UTIL_SplitString(@issuedOn,',');
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=1)) --YESTERDAY
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=1;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=2)) --Today
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=0;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=4)) --LAST 7 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=7;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=5)) --LAST 30 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=30;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=6)) --LAST 90 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=90;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=7)) --LAST 180 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=180;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=8)) --LAST 365 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=365;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=9)) --Greater than 365 Days ago
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)>365;
	END

	IF(@validUntil IS NOT NULL AND LEN(@validUntil)>0)
	BEGIN
		insert into @validityDatePeriods SELECT Item FROM UTIL_SplitString(@validUntil,',');	
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=2)) --Today
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=0;		
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=3)) --Tomorrow
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=1;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=10)) --Next 7 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=7;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=11)) --Next 30 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=30;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=12)) --Next 90 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=90;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=13)) --Next 180 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=180;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=14)) --Next 365 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=365;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=15)) --Greater than 365 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>365;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=0)) --No Expiry
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEADD(MINUTE,@timeZoneOffset,Valid_Until) IS NULL;
	END
	
	DECLARE @uniqueCertificates table(User_Certificate_ID INT);
	declare @tmp varchar(max);
	 
	IF((@validUntil IS NOT NULL AND LEN(@validUntil)> 0) AND (@issuedOn IS NOT NULL AND LEN(@issuedOn) > 0))
	BEGIN
		INSERT INTO @uniqueCertificates
		SELECT DISTINCT User_Certificate_ID from @issuedDateRangeCertificates INTERSECT
		SELECT DISTINCT User_Certificate_ID from @validityDateRangeCertificates;
	END
	ELSE
		INSERT INTO @uniqueCertificates
		SELECT DISTINCT User_Certificate_ID from @issuedDateRangeCertificates UNION
		SELECT DISTINCT User_Certificate_ID from @validityDateRangeCertificates;
	SET @tmp = '';
	SELECT @certCount=COUNT(DISTINCT User_Certificate_Id) from @uniqueCertificates;
	IF(@certCount>1)
	BEGIN
		select @tmp = @tmp + CAST( User_Certificate_Id AS VARCHAR) + ',' from @uniqueCertificates; 
		select @tmp=SUBSTRING(@tmp, 0, LEN(@tmp));
	END
	ELSE IF(@certCount=1)
		SELECT @tmp=CAST(User_Certificate_Id AS VARCHAR) from @uniqueCertificates;
	SET @certificateIdsByFilter=@certificateIdsByFilter+@tmp;	
	IF(LEN(@certificateIdsByFilter)>0)
		SET @whereClause=@whereClause + ' AND uc.User_Certificate_ID in ('+@certificateIdsByFilter+')';
	DECLARE @QueryWithoutLimit NVARCHAR(MAX);
	DECLARE @CountQuery NVARCHAR(MAX);
	DECLARE @orderbyClause NVARCHAR(MAX);
	SET @orderbyClause=N' order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) ';

	DECLARE @allowedUserIdsForAdminAccessCount INT 
	DECLARE @restrictedAdminQuery VARCHAR(MAX)
	SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

	IF(@allowedUserIdsForAdminAccessCount > 0)
	BEGIN 
	SET @whereClause = @whereClause + N' AND Users.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess('+ cast(@adminUserId as varchar(10)) +'))'
	END


	SET @QueryWithoutLimit=N'
	SELECT
	Users.User_Id as [userId],
	(ISNULL(Users.First_Name,'''') + '' '' + ISNULL(Users.Last_Name,'''')) as [userFullName],
	Users.User_Name as [userName],
	Users.User_Status as [userStatus],
	Users.Email as [email],
	CASE WHEN uc.Certificate_Type=1 THEN m.Module_Name ELSE uc.Course_Accreditation_Name END as [courseAccreditationName],
	uc.Issuing_Authority as [issuingAuthority],
	uc.Certificate_Type as [certificateType],
	DATEADD(MINUTE,'+CAST(@timeZoneOffset as varchar)+',uc.Issued_On) as [issuedOn],
	DATEADD(MINUTE,'+CAST(@timeZoneOffset as varchar)+',uc.Valid_Until) as [validUntil],
	uc.User_Certificate_ID as [userCertificateId],
	uc.Certificate_Entity_Id as [certificateEntityId],
	uc.Certificate_Image_URL as [certificateImageUrl],
	uc.Updated_On as [updatedOn],
	uc.MetaData as [metaData],
	CASE WHEN uc.Certificate_Type = 1
	THEN
	CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(mad.Completed_On,''yyyy-MM-dd''))
	ELSE
	NULL
	END as uniqueId,
	uc.Certificate_PDF_URL as [certificatePdfUrl],
	' + @ColumnName + '
	from Users
	left outer join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	inner join User_Certificates as uc on Users.User_Id = uc.User_Id
	LEFT OUTER join Module_Audiences as mad on uc.Certificate_Entity_Id = mad.Module_id  AND uc.User_Id = mad.User_Id
	left outer join Modules as m on m.Module_Id=uc.Certificate_Entity_Id ' + @whereClause + ' ';
	SET @Query = @QueryWithoutLimit +@orderbyClause + @limitAndOffsetString;
	SET @CountQuery=N'
	SELECT COUNT(1) FROM ( ' + @QueryWithoutLimit + ' ) actualQuery';
	Select * from #applicableFilters;	
	EXEC (@Query);
	CREATE TABLE #countTable (totalCount int);
	INSERT INTO #countTable
	EXEC (@CountQuery);
	SELECT @totalCount=totalCount from #countTable;
END
GO


IF COL_LENGTH('Evaluation_Audiences', 'Evaluation_End_Date') IS NULL
BEGIN
   ALTER TABLE Evaluation_Audiences ADD Evaluation_End_Date DATETIME;
END

GO

IF COL_LENGTH('Evaluation_Audiences_Deleted', 'Evaluation_End_Date') IS NULL
BEGIN
   ALTER TABLE Evaluation_Audiences_Deleted ADD Evaluation_End_Date DATETIME;
END

GO


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluteesForEvaluationCategory
@userId INT,
@evaluationId INT,
@evaluationRunId INT,
@evaluationCategory INT
AS

BEGIN

select
Evaluatee_User_Id as EvaluteeUserId,
User_Name as EvaluteeUserName,
CONCAT(First_Name,' ',Last_Name) as EvaluteeName,
Profile_Pic as EvaluteeImage,
(
	select
	Evaluation_Response_Id as EvaluationResponseId,
	Evaluation_Responses.Evaluation_Id as EvaluationId,
	Evaluation_Run_Id as EvaluationRunId,
	Evaluator_User_Id as EvaluatorUserId,
	Evaluatee_User_Id as EvaluteeUserId,
	Evaluation_Responses.Evaluation_Question_Id as EvaluationQuestionId,
	Evaluation_Responses.Points,
	Evaluation_Questions.Points as TotalPoints,
	Yes_Or_No as YesOrNo,
	Choice,
	Response_Text as ResponseText,
	Evaluation_Skill_Id as SkillId
	from
	Evaluation_Responses
	inner join Evaluation_Questions on Evaluation_Responses.Evaluation_Id = Evaluation_Questions.Evaluation_Id and Evaluation_Responses.Evaluation_Question_Id = Evaluation_Questions.Evaluation_Question_Id
	where Evaluation_Responses.Evaluation_Id = @evaluationId
	and Evaluation_Run_Id = @evaluationRunId
	and Evaluator_User_Id = @userId
	and Evaluatee_User_Id = Evaluation_Audiences.Evaluatee_User_Id
	FOR JSON PATH
) as Responses
from
Evaluations
inner join Evaluation_Audiences on Evaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id
inner join Users on Evaluation_Audiences.Evaluatee_User_Id = Users.User_Id
where 
Evaluations.Evaluation_Id = @evaluationId and 
Evaluation_Audiences.Evaluation_Run_Id = @evaluationRunId and
Evaluator_User_Id = @userId and 
Evaluation_Type = 2
and Evaluation_Category = @evaluationCategory
and (Evaluation_End_Date is null or GETUTCDATE() <= Evaluation_End_Date)

END

GO


CREATE OR ALTER  PROCEDURE [dbo].[Evaluations_InsertEvaluationRun]
	@evaluationId INT,
	@evaluationRunType INT,
	@evaluationRunEntityId INT,
	@evaluationRunDescription NVARCHAR(200),
	@evaluationRunLaunchDate DATETIME,
	@audienceCount INT,
	@audienceCompleted INT,
	@userAttributes NVARCHAR(MAX)
AS
BEGIN

DECLARE @evaluationRunId INT
INSERT INTO Evaluation_Runs
(
	Evaluation_Id,
	Evaluation_Run_Type,
	Evaluation_Run_Entity_Id,
	Evaluation_Run_Description,
	Evaluation_Run_Launch_Date,
    Audience_Count,
    Audience_Completed,
	User_Attributes,
    Updated_On
)
VALUES
(
	@evaluationId,
	@evaluationRunType,
	@evaluationRunEntityId,
	@evaluationRunDescription,
	@evaluationRunLaunchDate,
    @audienceCount,
    @audienceCompleted,
	@userAttributes,
    GETUTCDATE()
)

SET @evaluationRunId = (SELECT CAST(SCOPE_IDENTITY() AS INT));
DECLARE @loopCounter INT = 1
WHILE @loopCounter <= 3
BEGIN
    INSERT INTO Evaluation_Aggregations
    (
	    Evaluation_Id,
	    Evaluation_Run_Id,
	    Evaluation_Question_Id,
        External_Question_Id,
        Aggregation_Type,
        Aggregation_Value,
        Choices,
        Updated_On
    )
    select
	Evaluation_Id,
	@evaluationRunId,
	Evaluation_Question_Id,
	External_Question_Id,
	@loopCounter,
	0,
	case 
	when Evaluation_Question_Type = 1 and @loopCounter in (1,3) then 
    (
        (
		    select cast(n as varchar(3)) as label,0 as aggregateValue 
			from (values(1),(2),(3),(4),(5),(6),(7),(8),(9),(10))a(n) where n < = Points
			FOR JSON PATH
	    )
    ) 
	when Evaluation_Question_Type = 2 and @loopCounter in (1,3) then 
    (
        (
		    select * from
		    (
			    select 'yes' as label,0 as aggregateValue
			    UNION
			    select 'no' as label,0 as aggregateValue
		    )a
		    FOR JSON PATH
	    )
    )
    when Evaluation_Question_Type = 3 and @loopCounter in (1,3) then
    (
        select label, 0 as aggregateValue

        from OPENJSON(Choices)
        WITH
        (
            label NVARCHAR(500) '$.label'
        )

        FOR JSON PATH
    )

    end,
	GETUTCDATE()
    from Evaluation_Questions
    WHERE Evaluation_Id =  @evaluationId

    SET @loopCounter = @loopCounter + 1
END

DECLARE @entityId INT
DECLARE @evaluationType INT

select @entityId = Evaluation_Entity_Id,@evaluationType = Evaluation_Type from Evaluations where Evaluation_Id = @evaluationId

IF @evaluationType = 1
BEGIN
	INSERT INTO Evaluation_Audiences
	(
		Evaluation_Id,
		Evaluation_Run_Id,
		Evaluator_User_Id,
		Evaluatee_User_Id,
		Evaluation_Category,
		Evaluation_Status,
		Updated_On
	)
	select
	@evaluationId,
	@evaluationRunId,
	User_Id,
	User_Id,
	1,
	0,
	GETUTCDATE()
	from
	Module_Audiences 
	where 
	Module_ID = @entityId AND
	(
		@evaluationRunEntityId is null 
		or 
		(
			Audience_Metadata is not null and 
			Audience_Metadata <> '' and 
			ISJSON(Audience_Metadata) > 0 and 
			CAST(JSON_VALUE(Audience_Metadata,'$.batchId') as int) = @evaluationRunEntityId
		)
	)
END
IF NULLIF(@userAttributes,'') is null
BEGIN
	 UPDATE Evaluation_Runs SET User_Attributes = 
	 (
		select Target_Criteria from Evaluations where Evaluation_Id = @evaluationId
	 ) 
	 where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId
END


select  @evaluationRunId;

END

GO


CREATE OR ALTER PROCEDURE [dbo].[GetOrganisationReportByModules]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@skillId INT,
	@isComplete INT = null,
	@isParticipation INT = null,
	@startDate DATETIME = null,
	@endDate DATETIME = null
AS
BEGIN

--IF OBJECT_ID('tempdb..#cteUserManager') IS NOT NULL
--    DROP TABLE #cteUserManager

--IF OBJECT_ID('tempdb..#cteAssesmentEngagementDetails') IS NOT NULL
--    DROP TABLE #cteAssesmentEngagementDetails

--IF OBJECT_ID('tempdb..#cteModuleAudiences') IS NOT NULL
--    DROP TABLE #cteModuleAudiences

--IF OBJECT_ID('tempdb..#cteModuleHasAssesmentsForManager') IS NOT NULL
--    DROP TABLE #cteModuleHasAssesmentsForManager

CREATE TABLE #cteUserManager
(
User_Id INT
)


CREATE TABLE #cteAssesmentEngagementDetails
(
Activity_ID INT,
Module_Id INT,
UserCount INT,
PassPercentage DECIMAL(5,2),
AverageScore  DECIMAL(5,2)
)


CREATE TABLE #cteModuleAudiences
(
Module_Id INT,
User_Id INT,
Completion_Percentage FLOAT,
Is_Complete BIT
)

CREATE TABLE #cteModuleHasAssesmentsForManager
(
Module_Id INT,
HasAssesments INT
);

WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
)
insert into #cteUserManager

select * from cteUserManager

insert into #cteModuleAudiences

select 
Module_Id,
Module_Audiences.User_Id,
Completion_Percentage,
Is_Complete
from Module_Audiences 
inner join #cteUserManager on Module_Audiences.User_Id = #cteUserManager.User_Id
where 
(
	@startDate is null
	or
	Completed_On >= @startDate
)
and
(
	@endDate is null
	or
	Completed_On <= @endDate
)

insert into #cteModuleHasAssesmentsForManager

select 
Module_Id,
case when dbo.HasAssesmentsForManager(@managerId,@managerTypeId,@reporteeType,null,Module_Id) = 1
then 1 else 0 end
as HasAssesments
from
(
	select distinct Module_Id from #cteModuleAudiences
)a

insert into #cteAssesmentEngagementDetails

select
Activity_ID,
(
	select top 1 Module_Id from Module_Activities_Mapping where Activity_Id = outerActivities.Activity_Id
) as Module_Id,
(
	SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
	Learner_Activity_Analytics
	where Activity_Id = outerActivities.Activity_Id and
	User_Id IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as UserCount,
(
	cast
	(
		(
			select COUNT(UserId)
			from ActivityScores_View
			where activityId = outerActivities.Activity_Id and Result = 'Pass' and
			UserId IN
			(
				SELECT User_Id FROM #cteUserManager
			)
		)
	as decimal(5,2))
	/
	ISNULL
	(
		(
			NULLIF
			(
				(
					SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
					Learner_Activity_Analytics
					where Activity_Id = outerActivities.Activity_Id and
					User_Id IN
					(
						SELECT User_Id FROM #cteUserManager
					)
				)
			,0)
		)
	,1) * 100
) as PassPercentage,
(
	select AVG(UserScorePercentage)
	from ActivityScores_View
	where activityId = outerActivities.Activity_Id and
	UserId IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as AverageScore
from Activities outerActivities
where Activity_ID in
(
	select
	activityId
	FROM #cteModuleAudiences
	INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON #cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND #cteModuleAudiences.User_ID = ActivityScores_View.UserId
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND #cteModuleAudiences.User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
)

select
M.Module_Id as ModuleId,
M.Module_Name as ModuleName,
M.Module_Image_URL as ModuleImage,
Module_Type as ModuleType,
Skills.Skill_Id as SkillId,
Skill_Name as SkillName,
(
	select count(distinct User_Id) from #cteModuleAudiences
	INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND #cteModuleAudiences.Module_Id =  M.Module_Id
) as UserCount,
(
	select COUNT(User_Id) from
	(
		SELECT distinct #cteModuleAudiences.User_Id FROM #cteModuleAudiences
		INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON #cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND #cteModuleAudiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id
		AND Modules.Module_Type = 1 
			
		UNION

		SELECT distinct User_Id FROM #cteModuleAudiences
		INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type IN (2,3)
		AND Modules.Module_Id = M.Module_Id
		AND #cteModuleAudiences.Completion_Percentage > 0

		UNION

		SELECT distinct User_Id FROM #cteModuleAudiences
		INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 4
		AND Modules.Module_Id = M.Module_Id
		AND #cteModuleAudiences.Is_Complete = 1
	) a
) as ParticipationCount,
(
	SELECT COUNT(distinct User_Id) FROM #cteModuleAudiences
	INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID and Is_Complete = 1
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id 
) as CompletionCount,
case when HasAssesments = 1
then
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN #cteModuleAudiences on Module_Activities_Mapping.Module_ID = #cteModuleAudiences.Module_ID
	INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id and 
	((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
)
else 0 end as AssesmentCount,
case when HasAssesments = 1
then
ISNULL
(
(
	select COUNT(User_Id) from
	(
		SELECT DISTINCT #cteModuleAudiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN #cteModuleAudiences on Module_Activities_Mapping.Module_ID = #cteModuleAudiences.Module_ID and Learner_Activity_Analytics.User_Id = #cteModuleAudiences.User_Id
		INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id and 
		((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3))

		UNION

		SELECT DISTINCT #cteModuleAudiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN #cteModuleAudiences on Module_Activities_Mapping.Module_ID = #cteModuleAudiences.Module_ID and Learner_Activity_Analytics.User_Id = #cteModuleAudiences.User_Id
		INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id and 
		(Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')
	)a
),0) 
else 0 end as AssesmentUserCount,
case when HasAssesments = 1
then
ISNULL
(
	(
		select cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where Module_Id = M.Module_Id
	)
,0) 
else 0 end as PassPercentage,
case when HasAssesments = 1
then
ISNULL
(
	(
		select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where Module_Id = M.Module_Id
	)
,0) 
else 0 end as AverageScore
from Modules M
inner join Skills on M.Skill_Id = Skills.Skill_Id
inner join #cteModuleHasAssesmentsForManager on M.Module_Id = #cteModuleHasAssesmentsForManager.Module_Id
where M.Skill_Id = ISNULL(@skillId,M.Skill_Id) and 
(M.Module_State in (2,4)  or (M.Module_Type = 4 and M.Module_State in (2,3)) or (M.Module_Type =  2 and M.Module_State = 1))
and
(
	(@isParticipation is null)
	or
	(
		@isParticipation =  1 
		and 
		Module_Type = 1
		and
		exists
		(
			select Activity_Id from Learner_Activity_Analytics where
			Activity_Id in
			(
			select Activity_Id from Module_Activities_Mapping where Module_Id = M.Module_Id
			)
			and User_Id in
			(
				select User_Id from #cteModuleAudiences
			)
		)
	)
	or
	(
		@isParticipation =  1 
		and 
		Module_Type IN (2,3,4)
		and
		exists
		(
			select Module_Id from #cteModuleAudiences where Module_Id = M.Module_Id and Completion_Percentage > 0
		)
	)
)
and
(
	(@isComplete is null)
	or
	(
		@isComplete = 1
		and
		exists
		(
			select Module_Id from #cteModuleAudiences where Module_Id = M.Module_Id and Is_Complete = 1
		)
	)
)
Order By M.Module_Name


END

GO


Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.enableGameinarWidget',CAST(0 AS BIT)) Where Setting_Id = 42
GO
