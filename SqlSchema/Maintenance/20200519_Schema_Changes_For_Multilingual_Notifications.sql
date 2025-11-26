
-- New App Setting for clientDefaults (language) under System Settings JSON - Setting 42
-- By Vasanth
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.clientDefaults') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for clientDefaults under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.clientDefaults', 
			JSON_QUERY('{"defaultUserLanguage": "en"}')
		)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for clientDefaults already present under Setting_Id = 42';
GO

-- Create new table for Constants_Notification_Types
IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_TYPE='BASE TABLE' 
				AND TABLE_NAME='Constants_Notification_Types')
BEGIN
	PRINT 'Creating new table Constants_Notification_Types'

	CREATE TABLE [dbo].[Constants_Notification_Types](
		[Notification_Type_Id] [int] IDENTITY(1,1) NOT NULL,
		[Notification_Type_Name] [nvarchar](100) NOT NULL,
		[Notification_Text] [nvarchar](1000) NOT NULL,
		[MetaData] [nvarchar](4000) NULL,
		[Locale_Settings] [nvarchar](max) NULL,
	 CONSTRAINT [PK_Constants_Notification_Types] PRIMARY KEY CLUSTERED 
	(
		[Notification_Type_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

-- Populate table Constants_Notification_Types 
IF (SELECT COUNT(*) FROM Constants_Notification_Types) = 0
BEGIN
	PRINT 'Inserting existing Notifications into Constants_Notification_Types'

	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('ADDED_TO_SKILLNAME', 'You have been added to the {term_skill_short_1} "{0}".')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('MODULE_PUBLISHED', 'You have been assigned to a {term_selfpaced_module_1} "{0}".')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('LIVE_MODULE_SCHEDULED', 'A {term_live_module_1} "{0}" has been scheduled for {1}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('BUZZ_POST_CREATED_TYPE_GREATER_THAN_1', 'You have a new post on {0} {1} from {2} {3}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('BUZZ_POST_CREATED', 'You have a new post on {term_buzz_1} {0} from user {1} {2}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('BUZZPOST_COMMENT_TYPE_GREATER_THAN_1', '{0} {1} + {2} others commented to your post on {3}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('ONEPERSON_BUZZPOST_COMMENT_TYPE_GREATER_THAN_1', '{0} {1} commented to your post on {2}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('BUZZPOST_COMMENT', '{0} {1} + {2} others commented to your post on {term_buzz_1}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('ONEPERSON_BUZZPOST_COMMENT', '{0} {1} commented to your post on {term_buzz_1}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('REPLIED_TO_BUZZPOST_TYPE_GREATER_THAN_1', '{0} {1} + {2} others replied to your post on {3}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('ONE_PERSON_REPLIED_TO_BUZZPOST_TYPE_GREATER_THAN_1', '{0} {1} replied to your post on {2}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('REPLIED_TO_BUZZPOST', '{0} {1} + {2} others replied to your post on {term_buzz_1}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('ONE_PERSON_REPLIED_TO_BUZZPOST', '{0} {1} replied to your post on {term_buzz_1}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('STUDENT_ACTIVITY_LAUNCH_NOTIFICATION', 'A new activity "{0}" has been assigned to you under {1}')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('STUDENT_ACTIVITY_LAUNCH_NOTIFICATION_WITH_ACTIVITYTYPE', 'A new {0} "{1}" has been assigned to you under {2}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('LIVE_MODULE_STARTED', '{term_live_module_1} on {0} has started.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('CLASSROOM_INVITED_NOTIFICATION', 'You are invited to the {term_classroom_module_1} "{0}".')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('CLASSROOM_COMPLETED_NOTIFICATION', 'You have a survey pending for {0}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('CLASSROOM_INSTRUCTOR_INVITE_NOTIFICATION', 'You have been invited to instruct a {0} on {1}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('CLASSROOM_INSTRUCTOR_BATCH_CHANGE_NOTIFICATION', 'Changes have been made to the batch you are an instructor under {0}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('CLASSROOM_LEARNER_BATCH_CHANGE_NOTIFICATION', 'Changes have been made to the batch you are enrolled under {0}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('CLASSROOM_INSTRUCTOR_BATCH_DELETE_NOTIFICATION', 'The batch you were an instructor under {term_classroom_module_1} "{0}", has been deleted.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('CLASSROOM_LEARNER_BATCH_DELETE_NOTIFICATION', 'The batch you were enrolled under {term_classroom_module_1} "{0}", has been deleted.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('CLASSROOM_LEARNER_STATUS_CHANGE_NOTIFICATION', 'Your status on {term_classroom_module_1} "{2}" has changed from {0} to {1}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('CLASSROOM_LEARNER_BATCH_AVAILABLE_NOTIFICATION', 'There are batches available for {term_classroom_module_1} "{0}", you are waitlisted in.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('CLASSROOM_PUBLISHED_IN_SKILL', 'A {term_classroom_module_1} "{0}" has been published under {1}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('TEAM_INVITE', 'You have been invited to join the {term_team_1} "{0}" by {1}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('TEAM_REQUEST', '{0} has requested to join your {term_team_1} "{1}".')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('TEAM_ADD', 'You have been added as a member on the {term_team_1} "{0}".')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('TEAM_REJECT', 'Your request to join in the {term_team_1} "{0}" has been rejected.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('JOURNEY_ASSIGNED', 'You have been assigned to a {term_journey_1} "{1}".')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('ASSIGNMENT_SUBMITTED_MORE', '{0} {1}, {2} {3} and {4} more submitted a response for "{5}" under the {term_module_1} "{6}".')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('ASSIGNMENT_SUBMITTED_TWO', '{0} {1} and {2} {3} submitted a response for "{4}" under the {term_module_1} "{5}".')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('ASSIGNMENT_SUBMITTED', '{0} {1} has submitted a response for "{2}" under the {term_module_1} "{3}".')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('NOMINATION_INVITE', 'You have been asked to nominate yourself to a {term_classroom_module_1} "{0}".')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('SP_DUE_DATE_CHANGE', 'The due date for the {term_module_1} "{0}" has been reset to {1}.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('SP_PROGRESS_RESET', 'The {term_module_1} "{0}" has been reset by the trainer.')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('SP_UNENROLL', 'You have been un-enrolled from the {term_module_1} "{0}".')
	INSERT INTO Constants_Notification_Types ([Notification_Type_Name],[Notification_Text]) VALUES ('MOOC_PUBLISH', 'You have been assigned to a {term_mooc_module_1} "{0}".')

END

GO

-- Updating Locale_Settings for Constants_Notification_Types Tables with test data for Indonesian and Thai
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have been added to the {term_skill_short_1} \"{0}\".","th":"TH - You have been added to the {term_skill_short_1} \"{0}\"."}}' WHERE Notification_Type_Name='ADDED_TO_SKILLNAME'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have been assigned to a {term_selfpaced_module_1} \"{0}\".","th":"TH - You have been assigned to a {term_selfpaced_module_1} \"{0}\"."}}' WHERE Notification_Type_Name='MODULE_PUBLISHED'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - A {term_live_module_1} \"{0}\" has been scheduled for {1}.","th":"TH - A {term_live_module_1} \"{0}\" has been scheduled for {1}."}}' WHERE Notification_Type_Name='LIVE_MODULE_SCHEDULED'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have a new post on {0} {1} from {2} {3}.","th":"TH - You have a new post on {0} {1} from {2} {3}."}}' WHERE Notification_Type_Name='BUZZ_POST_CREATED_TYPE_GREATER_THAN_1'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have a new post on {term_buzz_1} {0} from user {1} {2}.","th":"TH - You have a new post on {term_buzz_1} {0} from user {1} {2}."}}' WHERE Notification_Type_Name='BUZZ_POST_CREATED'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} {1} + {2} others commented to your post on {3}.","th":"TH - {0} {1} + {2} others commented to your post on {3}."}}' WHERE Notification_Type_Name='BUZZPOST_COMMENT_TYPE_GREATER_THAN_1'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} {1} commented to your post on {2}.","th":"TH - {0} {1} commented to your post on {2}."}}' WHERE Notification_Type_Name='ONEPERSON_BUZZPOST_COMMENT_TYPE_GREATER_THAN_1'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} {1} + {2} others commented to your post on {term_buzz_1}.","th":"TH - {0} {1} + {2} others commented to your post on {term_buzz_1}."}}' WHERE Notification_Type_Name='BUZZPOST_COMMENT'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} {1} commented to your post on {term_buzz_1}.","th":"TH - {0} {1} commented to your post on {term_buzz_1}."}}' WHERE Notification_Type_Name='ONEPERSON_BUZZPOST_COMMENT'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} {1} + {2} others replied to your post on {3}.","th":"TH - {0} {1} + {2} others replied to your post on {3}."}}' WHERE Notification_Type_Name='REPLIED_TO_BUZZPOST_TYPE_GREATER_THAN_1'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} {1} replied to your post on {2}.","th":"TH - {0} {1} replied to your post on {2}."}}' WHERE Notification_Type_Name='ONE_PERSON_REPLIED_TO_BUZZPOST_TYPE_GREATER_THAN_1'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} {1} + {2} others replied to your post on {term_buzz_1}.","th":"TH - {0} {1} + {2} others replied to your post on {term_buzz_1}."}}' WHERE Notification_Type_Name='REPLIED_TO_BUZZPOST'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} {1} replied to your post on {term_buzz_1}.","th":"TH - {0} {1} replied to your post on {term_buzz_1}."}}' WHERE Notification_Type_Name='ONE_PERSON_REPLIED_TO_BUZZPOST'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - A new activity \"{0}\" has been assigned to you under {1}","th":"TH - A new activity \"{0}\" has been assigned to you under {1}"}}' WHERE Notification_Type_Name='STUDENT_ACTIVITY_LAUNCH_NOTIFICATION'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - A new {0} \"{1}\" has been assigned to you under {2}.","th":"TH - A new {0} \"{1}\" has been assigned to you under {2}."}}' WHERE Notification_Type_Name='STUDENT_ACTIVITY_LAUNCH_NOTIFICATION_WITH_ACTIVITYTYPE'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {term_live_module_1} on {0} has started.","th":"TH - {term_live_module_1} on {0} has started."}}' WHERE Notification_Type_Name='LIVE_MODULE_STARTED'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You are invited to the {term_classroom_module_1} \"{0}\".","th":"TH - You are invited to the {term_classroom_module_1} \"{0}\"."}}' WHERE Notification_Type_Name='CLASSROOM_INVITED_NOTIFICATION'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have a survey pending for {0}.","th":"TH - You have a survey pending for {0}."}}' WHERE Notification_Type_Name='CLASSROOM_COMPLETED_NOTIFICATION'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have been invited to instruct a {0} on {1}.","th":"TH - You have been invited to instruct a {0} on {1}."}}' WHERE Notification_Type_Name='CLASSROOM_INSTRUCTOR_INVITE_NOTIFICATION'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - Changes have been made to the batch you are an instructor under {0}.","th":"TH - Changes have been made to the batch you are an instructor under {0}."}}' WHERE Notification_Type_Name='CLASSROOM_INSTRUCTOR_BATCH_CHANGE_NOTIFICATION'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - Changes have been made to the batch you are enrolled under {0}.","th":"TH - Changes have been made to the batch you are enrolled under {0}."}}' WHERE Notification_Type_Name='CLASSROOM_LEARNER_BATCH_CHANGE_NOTIFICATION'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - The batch you were an instructor under {term_classroom_module_1} \"{0}\", has been deleted.","th":"TH - The batch you were an instructor under {term_classroom_module_1} \"{0}\", has been deleted."}}' WHERE Notification_Type_Name='CLASSROOM_INSTRUCTOR_BATCH_DELETE_NOTIFICATION'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - The batch you were enrolled under {term_classroom_module_1} \"{0}\", has been deleted.","th":"TH - The batch you were enrolled under {term_classroom_module_1} \"{0}\", has been deleted."}}' WHERE Notification_Type_Name='CLASSROOM_LEARNER_BATCH_DELETE_NOTIFICATION'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - Your status on {term_classroom_module_1} \"{2}\" has changed from {0} to {1}.","th":"TH - Your status on {term_classroom_module_1} \"{2}\" has changed from {0} to {1}."}}' WHERE Notification_Type_Name='CLASSROOM_LEARNER_STATUS_CHANGE_NOTIFICATION'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - There are batches available for {term_classroom_module_1} \"{0}\", you are waitlisted in.","th":"TH - There are batches available for {term_classroom_module_1} \"{0}\", you are waitlisted in."}}' WHERE Notification_Type_Name='CLASSROOM_LEARNER_BATCH_AVAILABLE_NOTIFICATION'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - A {term_classroom_module_1} \"{0}\" has been published under {1}.","th":"TH - A {term_classroom_module_1} \"{0}\" has been published under {1}."}}' WHERE Notification_Type_Name='CLASSROOM_PUBLISHED_IN_SKILL'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have been invited to join the {term_team_1} \"{0}\" by {1}.","th":"TH - You have been invited to join the {term_team_1} \"{0}\" by {1}."}}' WHERE Notification_Type_Name='TEAM_INVITE'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} has requested to join your {term_team_1} \"{1}\".","th":"TH - {0} has requested to join your {term_team_1} \"{1}\"."}}' WHERE Notification_Type_Name='TEAM_REQUEST'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have been added as a member on the {term_team_1} \"{0}\".","th":"TH - You have been added as a member on the {term_team_1} \"{0}\"."}}' WHERE Notification_Type_Name='TEAM_ADD'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - Your request to join in the {term_team_1} \"{0}\" has been rejected.","th":"TH - Your request to join in the {term_team_1} \"{0}\" has been rejected."}}' WHERE Notification_Type_Name='TEAM_REJECT'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have been assigned to a {term_journey_1} \"{1}\".","th":"TH - You have been assigned to a {term_journey_1} \"{1}\"."}}' WHERE Notification_Type_Name='JOURNEY_ASSIGNED'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} {1}, {2} {3} and {4} more submitted a response for \"{5}\" under the {term_module_1} \"{6}\".","th":"TH - {0} {1}, {2} {3} and {4} more submitted a response for \"{5}\" under the {term_module_1} \"{6}\"."}}' WHERE Notification_Type_Name='ASSIGNMENT_SUBMITTED_MORE'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} {1} and {2} {3} submitted a response for \"{4}\" under the {term_module_1} \"{5}\".","th":"TH - {0} {1} and {2} {3} submitted a response for \"{4}\" under the {term_module_1} \"{5}\"."}}' WHERE Notification_Type_Name='ASSIGNMENT_SUBMITTED_TWO'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - {0} {1} has submitted a response for \"{2}\" under the {term_module_1} \"{3}\".","th":"TH - {0} {1} has submitted a response for \"{2}\" under the {term_module_1} \"{3}\"."}}' WHERE Notification_Type_Name='ASSIGNMENT_SUBMITTED'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have been asked to nominate yourself to a {term_classroom_module_1} \"{0}\".","th":"TH - You have been asked to nominate yourself to a {term_classroom_module_1} \"{0}\"."}}' WHERE Notification_Type_Name='NOMINATION_INVITE'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - The due date for the {term_module_1} \"{0}\" has been reset to {1}.","th":"TH - The due date for the {term_module_1} \"{0}\" has been reset to {1}."}}' WHERE Notification_Type_Name='SP_DUE_DATE_CHANGE'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - The {term_module_1} \"{0}\" has been reset by the trainer.","th":"TH - The {term_module_1} \"{0}\" has been reset by the trainer."}}' WHERE Notification_Type_Name='SP_PROGRESS_RESET'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have been un-enrolled from the {term_module_1} \"{0}\".","th":"TH - You have been un-enrolled from the {term_module_1} \"{0}\"."}}' WHERE Notification_Type_Name='SP_UNENROLL'
UPDATE Constants_Notification_Types SET Locale_Settings = N'{"Notification_Text":{"bh-ind":"BH - You have been assigned to a {term_mooc_module_1} \"{0}\".","th":"TH - You have been assigned to a {term_mooc_module_1} \"{0}\"."}}' WHERE Notification_Type_Name='MOOC_PUBLISH'

GO