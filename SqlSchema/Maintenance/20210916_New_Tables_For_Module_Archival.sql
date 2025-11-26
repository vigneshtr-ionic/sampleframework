IF COL_LENGTH('Module_Audiences_Archive', 'Archival_Type') IS NULL
BEGIN
   ALTER TABLE Module_Audiences_Archive
   ADD Archival_Type INT DEFAULT 1

DECLARE @v sql_variant 
SET @v = N'1 - Auto-reset, 2 - Module-Archive'
EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'Module_Audiences_Archive', N'COLUMN', N'Archival_Type'
	
END

IF OBJECT_ID ('Participant_Activity_Engagement_Analytics_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Participant_Activity_Engagement_Analytics_Archive from Participant_Activity_Engagement_Analytics
	ALTER TABLE Participant_Activity_Engagement_Analytics_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Learner_Activity_Completion_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Learner_Activity_Completion_Archive from Learner_Activity_Completion
	ALTER TABLE Learner_Activity_Completion_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END
IF OBJECT_ID ('Learner_Activity_Analytics_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Learner_Activity_Analytics_Archive from Learner_Activity_Analytics

	alter table Learner_Activity_Analytics_Archive
	drop column Analytics_Id

	alter table Learner_Activity_Analytics_Archive
	add Analytics_Id int

	ALTER TABLE Learner_Activity_Analytics_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Learner_Module_Summary_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Learner_Module_Summary_Archive from Learner_Module_Summary
	ALTER TABLE Learner_Module_Summary_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Quiz_Participants_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Quiz_Participants_Archive from Quiz_Participants
	ALTER TABLE Quiz_Participants_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Quiz_Participant_Answers_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Quiz_Participant_Answers_Archive from Quiz_Participant_Answers
	ALTER TABLE Quiz_Participant_Answers_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Quiz_Participants_Past_Attempts_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Quiz_Participants_Past_Attempts_Archive from Quiz_Participants_Past_Attempts
	ALTER TABLE Quiz_Participants_Past_Attempts_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Quiz_Participant_Answers_Past_Attempts_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Quiz_Participant_Answers_Past_Attempts_Archive from Quiz_Participant_Answers_Past_Attempts
	ALTER TABLE Quiz_Participant_Answers_Past_Attempts_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Quiz_Question_Objects_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Quiz_Question_Objects_Archive from Quiz_Question_Objects
	ALTER TABLE Quiz_Question_Objects_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END


IF OBJECT_ID ('Question_User_Responses_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Question_User_Responses_Archive from Question_User_Responses
	ALTER TABLE Question_User_Responses_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Question_Collection_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Question_Collection_Archive from Question_Collection
		
	alter table Question_Collection_Archive
	drop column Question_Id

	alter table Question_Collection_Archive
	add Question_Id int
	
	ALTER TABLE Question_Collection_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('File_Attachment_Pages_Archive', 'U') IS NULL
BEGIN
	select top 0 * into File_Attachment_Pages_Archive from File_Attachment_Pages

	alter table File_Attachment_Pages_Archive
	drop column Page_Sequence

	alter table File_Attachment_Pages_Archive
	add Page_Sequence int

	ALTER TABLE File_Attachment_Pages_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('File_Attachments_Archive', 'U') IS NULL
BEGIN

	select top 0 * into File_Attachments_Archive from File_Attachments

	alter table File_Attachments_Archive
	drop column Attachment_Id

	alter table File_Attachments_Archive
	add Attachment_Id int

	ALTER TABLE File_Attachments_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Assignment_Participants_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Assignment_Participants_Archive from Assignment_Participants
	ALTER TABLE Assignment_Participants_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('User_Preference_Archive', 'U') IS NULL
BEGIN
	select top 0 * into User_Preference_Archive from User_Preference
	ALTER TABLE User_Preference_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('User_Certificates_Archive', 'U') IS NULL
BEGIN
	select top 0 * into User_Certificates_Archive from User_Certificates

	alter table User_Certificates_Archive
	drop column User_Certificate_Id

	alter table User_Certificates_Archive
	add User_Certificate_Id int

	ALTER TABLE User_Certificates_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Module_Tag_Mapping_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Module_Tag_Mapping_Archive from Module_Tag_Mapping
	ALTER TABLE Module_Tag_Mapping_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Module_User_Defined_Field_Associations_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Module_User_Defined_Field_Associations_Archive from Module_User_Defined_Field_Associations
	ALTER TABLE Module_User_Defined_Field_Associations_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Module_Prerequisites_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Module_Prerequisites_Archive from Module_Prerequisites
	ALTER TABLE Module_Prerequisites_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Module_Remedial_Courses_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Module_Remedial_Courses_Archive from Module_Remedial_Courses
	ALTER TABLE Module_Remedial_Courses_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Module_Attribute_Values_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Module_Attribute_Values_Archive from Module_Attribute_Values
	ALTER TABLE Module_Attribute_Values_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Module_Batch_Instructors_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Module_Batch_Instructors_Archive from Module_Batch_Instructors
	ALTER TABLE Module_Batch_Instructors_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Module_Batches_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Module_Batches_Archive from Module_Batches

	alter table Module_Batches_Archive
	drop column Batch_Id

	alter table Module_Batches_Archive
	add Batch_Id int

	ALTER TABLE Module_Batches_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Batch_Sessions_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Batch_Sessions_Archive from Batch_Sessions

	alter table Batch_Sessions_Archive
	drop column Module_SessionRecord_Id

	alter table Batch_Sessions_Archive
	add Module_SessionRecord_Id int

	ALTER TABLE Batch_Sessions_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Module_Nomination_Invitees_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Module_Nomination_Invitees_Archive from Module_Nomination_Invitees
	ALTER TABLE Module_Nomination_Invitees_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Activities_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Activities_Archive from Activities

	alter table Activities_Archive
	drop column Activity_ID

	alter table Activities_Archive
	add Activity_ID int

	ALTER TABLE Activities_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Module_Activities_Mapping_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Module_Activities_Mapping_Archive from Module_Activities_Mapping
	ALTER TABLE Module_Activities_Mapping_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Journey_Modules_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Journey_Modules_Archive from Journey_Modules

	alter table Journey_Modules_Archive
	drop column Journey_Module_Key

	alter table Journey_Modules_Archive
	add Journey_Module_Key int

	ALTER TABLE Journey_Modules_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Journey_Mandatory_learning_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Journey_Mandatory_learning_Archive from Journey_Mandatory_learning

	ALTER TABLE Journey_Mandatory_learning_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Journey_User_Module_Sequencing_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Journey_User_Module_Sequencing_Archive from Journey_User_Module_Sequencing
	ALTER TABLE Journey_User_Module_Sequencing_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Quizzes_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Quizzes_Archive from Quizzes
	ALTER TABLE Quizzes_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Assignment_Rubrics_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Assignment_Rubrics_Archive from Assignment_Rubrics

	alter table Assignment_Rubrics_Archive
	drop column Rubric_Id

	alter table Assignment_Rubrics_Archive
	add Rubric_Id int

	ALTER TABLE Assignment_Rubrics_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Assignments_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Assignments_Archive from Assignments
	ALTER TABLE Assignments_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('FlashCard_Activity_Pages_Archive', 'U') IS NULL
BEGIN
	select top 0 * into FlashCard_Activity_Pages_Archive from FlashCard_Activity_Pages

	alter table FlashCard_Activity_Pages_Archive
	drop column FlashCard_Page_Id

	alter table FlashCard_Activity_Pages_Archive
	add FlashCard_Page_Id int

	ALTER TABLE FlashCard_Activity_Pages_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('FlashCard_Page_Items_Archive', 'U') IS NULL
BEGIN
	select top 0 * into FlashCard_Page_Items_Archive from FlashCard_Page_Items

	alter table FlashCard_Page_Items_Archive
	drop column FlashCard_Page_Item_Id

	alter table FlashCard_Page_Items_Archive
	add FlashCard_Page_Item_Id int

	ALTER TABLE FlashCard_Page_Items_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Activity_View_Log_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Activity_View_Log_Archive from Activity_View_Log
	ALTER TABLE Activity_View_Log_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Document_Activity_Details_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Document_Activity_Details_Archive from Document_Activity_Details
	ALTER TABLE Document_Activity_Details_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Document_Activity_Pages_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Document_Activity_Pages_Archive from Document_Activity_Pages

	alter table Document_Activity_Pages_Archive
	drop column Page_Sequence

	alter table Document_Activity_Pages_Archive
	add Page_Sequence int

	ALTER TABLE Document_Activity_Pages_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

IF OBJECT_ID ('Modules_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Modules_Archive from Modules

	alter table Modules_Archive
	drop column Module_ID

	alter table Modules_Archive
	add Module_ID int

	ALTER TABLE Modules_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()

	ALTER TABLE Modules_Archive
	ADD Archived_By INT
END


IF OBJECT_ID ('Leaderboard_Log_Archive', 'U') IS NULL
BEGIN
	select top 0 * into Leaderboard_Log_Archive from Leaderboard_Log

	ALTER TABLE Leaderboard_Log_Archive
	ADD Archived_On DATETIME DEFAULT GETUTCDATE()
END

