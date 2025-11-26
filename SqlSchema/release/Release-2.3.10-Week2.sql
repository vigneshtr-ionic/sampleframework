

IF OBJECT_ID ('User_Meta_Data_Archive', 'U') IS NULL
BEGIN
select top 0 * into User_Meta_Data_Archive from User_Meta_Data

ALTER TABLE User_Meta_Data_Archive add Archived_On DATETIME
END

GO

IF OBJECT_ID ('Skill_Users_Mapping_Archive', 'U') IS NULL
BEGIN
select top 0 * into Skill_Users_Mapping_Archive from Skill_Users_Mapping

ALTER TABLE Skill_Users_Mapping_Archive add Archived_On DATETIME
END

GO

IF OBJECT_ID ('Journey_User_Summary_Archive', 'U') IS NULL
BEGIN
select top 0 * into Journey_User_Summary_Archive from Journey_User_Summary

ALTER TABLE Journey_User_Summary_Archive add Archived_On DATETIME
END

GO

IF COL_LENGTH('Users', 'Is_Archived') IS NULL
BEGIN
	ALTER TABLE Users 
    ADD Is_Archived BIT NULL
END

GO

IF COL_LENGTH('Users_DELETED', 'Is_Archived') IS NULL
BEGIN
	ALTER TABLE Users_DELETED 
    ADD Is_Archived BIT NULL
END
GO










---- End of Script 1


CREATE OR ALTER PROCEDURE [dbo].[ArchiveUser]
@userId INT
AS

BEGIN

DECLARE @now datetime = GETUTCDATE();

BEGIN TRY
 
BEGIN TRANSACTION

        INSERT INTO Module_Audiences_Archive
                ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On, Started_On, Last_Accessed_On, Average_Score,Archival_Type )
        SELECT Module_Audiences.Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now, Started_On, Last_Accessed_On, Average_Score, 2 -- Module-Archival
        FROM Module_Audiences
        where User_Id = @userId

        -- Participant_Activity_Engagement_Analytics
        INSERT INTO Participant_Activity_Engagement_Analytics_Archive
				 ( Participant_Id, Participant_Session_Id, Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, Updated_On,Archived_On )
			SELECT Participant_Id, Participant_Session_Id, Participant_Activity_Engagement_Analytics.Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata,Updated_On, @now
        FROM  Participant_Activity_Engagement_Analytics
        Where Participant_Id = @userId

        DELETE Participant_Activity_Engagement_Analytics
        FROM  Participant_Activity_Engagement_Analytics
        where Participant_Id = @userId

        -- Learner_Activity_Completion
        INSERT INTO Learner_Activity_Completion_Archive
				 ( Activity_Id, User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent, Updated_On, Archived_On )
			SELECT Learner_Activity_Completion.Activity_Id, Learner_Activity_Completion.User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent,Updated_On,  @now
        FROM  Learner_Activity_Completion
        where User_Id = @userId

        DELETE Learner_Activity_Completion
        FROM  Learner_Activity_Completion
        where User_Id = @userId

        -- Learner_Activity_Analytics
        INSERT INTO Learner_Activity_Analytics_Archive
                ( Analytics_Id, User_Id, Activity_Id, Start_Time, End_Time, Meta_Data, Is_Accessed_Online, Updated_On, Archived_On )
        SELECT Analytics_Id, Learner_Activity_Analytics.User_Id, Learner_Activity_Analytics.Activity_Id, Start_Time, End_Time, Meta_Data, Is_Accessed_Online, Updated_On, @now
        FROM  Learner_Activity_Analytics
        where User_Id = @userId

        DELETE Learner_Activity_Analytics
        FROM  Learner_Activity_Analytics
        where User_Id = @userId

        -- Learner_Module_Summary
        INSERT INTO Learner_Module_Summary_Archive
				 ( Module_Id, User_Id, Completed_Activities, Updated_On, Archived_On )
			SELECT Learner_Module_Summary.Module_Id, Learner_Module_Summary.User_Id, Completed_Activities,Updated_On, @now
        FROM  Learner_Module_Summary
        where User_Id = @userId

        DELETE Learner_Module_Summary
        FROM  Learner_Module_Summary
        where User_Id = @userId

        -- Quiz_Participants
        INSERT INTO Quiz_Participants_Archive
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, @now, Timespent
        FROM  Quiz_Participants
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participants
        FROM  Quiz_Participants
        WHERE Participant_User_Id = @userId 

        -- Quiz_Participant_Answers
        INSERT INTO Quiz_Participant_Answers_Archive
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On,Archived_On, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings,Updated_On, @now, Participant_Answer_Data
        FROM  Quiz_Participant_Answers
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participant_Answers
        FROM  Quiz_Participant_Answers
        WHERE Participant_User_Id = @userId 

        -- Quiz_Participants_Past_Attempts 
        INSERT INTO Quiz_Participants_Past_Attempts_Archive
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent, Attempt_Number )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status,Updated_On, @now, Timespent, Attempt_Number
        FROM  Quiz_Participants_Past_Attempts
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participants_Past_Attempts
        FROM  Quiz_Participants_Past_Attempts
        WHERE Participant_User_Id = @userId 

        -- Quiz_Participant_Answers_Past_Attempts
        INSERT INTO Quiz_Participant_Answers_Past_Attempts_Archive
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On,Archived_On, Attempt_Number, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings,Updated_On, @now, Attempt_Number, Participant_Answer_Data
        FROM  Quiz_Participant_Answers_Past_Attempts
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participant_Answers_Past_Attempts
        FROM  Quiz_Participant_Answers_Past_Attempts
        WHERE Participant_User_Id = @userId 

        -- Question_User_Responses 
        INSERT INTO Question_User_Responses_Archive
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On,Archived_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData,Question_User_Responses.Updated_On, @now
        FROM  Question_User_Responses
        WHERE Question_User_Responses.User_Id = @userId

        DELETE Question_User_Responses
        FROM  Question_User_Responses
        WHERE Question_User_Responses.User_Id = @userId

        -- Assignment_Participants
        INSERT INTO Assignment_Participants_Archive
				 ( Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On,Archived_On )
			SELECT Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On,@now
        FROM Assignment_Participants
        WHERE Participant_User_Id = @userId 

        DELETE Assignment_Participants
        FROM Assignment_Participants
        WHERE Participant_User_Id = @userId 


        -- User_Certificates
        INSERT INTO User_Certificates_Archive
				 ( User_Certificate_Id, User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, Updated_On,Archived_On, MetaData, Certificate_PDF_Url )
			SELECT User_Certificate_Id, User_Certificates.User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until,Updated_On, @now, MetaData, Certificate_PDF_Url
        FROM User_Certificates
        WHERE User_Id = @userId

        DELETE User_Certificates
        FROM User_Certificates
        WHERE User_Id = @userId





        DELETE ma from Module_Audiences ma where User_Id = @userId



        INSERT INTO Journey_User_Module_Sequencing_Archive
        (Journey_Module_Key,Journey_Id,User_Id,Module_Start_Date,Module_End_Date,Updated_On,MetaData,Archived_On)
        SELECT Journey_User_Module_Sequencing.Journey_Module_Key,Journey_User_Module_Sequencing.Journey_Id,User_Id,Module_Start_Date,Module_End_Date,Journey_User_Module_Sequencing.Updated_On,MetaData,@now from Journey_User_Module_Sequencing 
        where User_Id = @userId

        DELETE jums from Journey_User_Module_Sequencing jums
        where User_Id = @userId

        INSERT INTO Activity_View_Log_Archive 
                (Activity_Id,User_Id,Allowed_View_Count,Updated_On,Archived_On)
        SELECT Activity_View_Log.Activity_Id,User_Id,Allowed_View_Count,Updated_On, @now
        FROM Activity_View_Log
        where User_Id = @userId

        DELETE Activity_View_Log
        FROM Activity_View_Log
        where User_Id = @userId

        -- Leaderboard log --
        INSERT INTO [dbo].[Leaderboard_Log_Archive]
        ([User_Id],[Event_Identifier],[Event_Date],[Event_Entity_Id],[Points_Earned],[Points_MetaData],[Updated_On],[Skill_Id],[Archived_On])
        SELECT [User_Id],[Event_Identifier],[Event_Date],[Event_Entity_Id],[Points_Earned],[Points_MetaData],[Updated_On],[Skill_Id],@now
        FROM [dbo].[Leaderboard_Log]
        where User_Id = @userId

        DELETE FROM Leaderboard_Log where User_Id = @userId

        INSERT INTO [dbo].[User_Meta_Data_Archive]
        ([User_Id],[Field_Id],[Field_Value],[Updated_On],[Archived_On])
        SELECT [User_Id],[Field_Id],[Field_Value],[Updated_On],@now
        FROM [dbo].[User_Meta_Data]
        where User_Id = @userId

        DELETE FROM User_Meta_Data where User_Id = @userId

		INSERT INTO [dbo].[Skill_Users_Mapping_Archive]
        ([Skill_ID],[User_Id],[User_Context_Id],[Is_User_Self_Enrolled],[Updated_On]
           ,[Skill_User_Role_Name],[Current_Competency_Level],[Current_Skill_Score]
           ,[Previous_Skill_Score],[Skill_Score_Updated_On],[Archived_On])
		SELECT [Skill_ID],[User_Id],[User_Context_Id],[Is_User_Self_Enrolled]
		,[Updated_On],[Skill_User_Role_Name],[Current_Competency_Level]
		,[Current_Skill_Score],[Previous_Skill_Score],[Skill_Score_Updated_On],@now
		FROM [dbo].[Skill_Users_Mapping]
		where User_Id = @userId

		DELETE FROM [Skill_Users_Mapping] where User_Id = @userId

		INSERT INTO [dbo].[Journey_User_Summary_Archive]
        ([Journey_Id],[User_Id],[Learning_Items_Assigned],[Learning_Items_Completed]
		  ,[Learning_Items_Count],[Is_Complete],[Archived_On])
		SELECT [Journey_Id],[User_Id],[Learning_Items_Assigned]
		,[Learning_Items_Completed],[Learning_Items_Count],[Is_Complete],@now
		FROM [dbo].[Journey_User_Summary]
		where User_Id = @userId

		DELETE FROM [Journey_User_Summary] where User_Id = @userId

        DELETE FROM UDF_Summary where User_Id = @userId

        UPDATE Users set Is_Archived = 1,Updated_On = GETUTCDATE() where User_Id = @userId


        
       COMMIT TRANSACTION;

END TRY

BEGIN CATCH 

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW


END CATCH
END

GO
---- End of Script 2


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
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent, Attempt_Number )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status,Updated_On, @now, Timespent, Attempt_Number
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


CREATE OR ALTER PROCEDURE [dbo].[SelfPacedAudienceBulkReset]
	-- Add the parameters for the stored procedure here
	@userIdsJson NVARCHAR(MAX),
	@moduleId INT,
	@isAutoReset BIT = 0,
	@isUnenrollment BIT = 0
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
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On, Started_On, Last_Accessed_On, Average_Score,Archival_Type )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now, Started_On, Last_Accessed_On, Average_Score, 1 -- Auto-Reset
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

			IF @isUnenrollment <> 1
			BEGIN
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
---- End of Script 5


UPDATE Application_Settings SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.excludePastDueModulesInTodo',CAST(0 AS BIT)) WHERE Setting_Id = 42
GO
---- End of Script 6


CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null,
@excludePastDueModules BIT = 0
AS  
  
BEGIN  
  
--DROP TABLE IF EXISTS #tblSPModules
--DROP TABLE IF EXISTS #tblLiveModules
--DROP TABLE IF EXISTS #tblILTModules
--DROP TABLE IF EXISTS #tblMoocModules
--DROP TABLE IF EXISTS #tblAccessibleModules
--DROP TABLE IF EXISTS #tblDefaultSorted
--DROP TABLE IF EXISTS #tblFinalResult
--DROP TABLE IF EXISTS #allModulesToFilter
--DROP TABLE IF EXISTS #applicableFilters
--DROP TABLE IF EXISTS #FilteredSkillIds
--DROP TABLE IF EXISTS #tblIncompleteModuleIds
--DROP TABLE IF EXISTS #tblIncompleteSPModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteLiveModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteMoocModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteILTModuleDetails

create table #tblIncompleteModuleIds
(
	Module_Id int
)

create table #tblIncompleteSPModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_Metadata nvarchar(max),
	Module_Due_Date datetime
)

create table #tblIncompleteLiveModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_State int,
	Module_Metadata nvarchar(max)
)

create table #tblIncompleteMoocModuleDetails
(
	Module_Id int,
	Module_Type int
)

create table #tblIncompleteILTModuleDetails
(
	Module_Id int,
	Module_Type int
)

CREATE TABLE #tblAccessibleModules  
(  
 moduleId INT,
 moduleType INT,
 modulePriority INT, -- 1 - ILT, 2 - Live, 3 - SP, 4 - MOOC  
 dueDate DATETIME,
 lastAccessedOn DATETIME, 
 enrolledOn DATETIME  
);  

CREATE TABLE #tblSPModules 
(  
 moduleId INT,
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #tblLiveModules  
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME, 
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

CREATE TABLE #tblILTModules  
( 
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);

CREATE TABLE #tblMoocModules  
(  
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #FilteredSkillIds  
(  
	Skill_Id INT 
)

insert into #tblIncompleteModuleIds
select Module_Id from Module_Audiences where User_Id = @userId and Is_Complete = 0

-- All SkillIds or if @forSkills is provided only @forSkills or if @excludeSkills is provided SkillIds excluding @excludeSkills from either all skills or @forSkills will be inserted below.

insert into #FilteredSkillIds
select Skill_Id from Skills
LEFT JOIN
(
	select value as forSkillId from STRING_SPLIT(@forSkills,',')
)forSkills ON Skills.Skill_Id = forSkills.forSkillId
LEFT JOIN
(
	select value as excludeSkillId  from STRING_SPLIT(@excludeSkills,',')
)excludeSkills on Skills.Skill_Id = excludeSkills.excludeSkillId
where (@forSkills is null or forSkillId is not null) and (@excludeSkills is null or excludeSkillId is null)

insert into #tblIncompleteSPModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_Metadata,Module_Due_Date from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 1 and Module_State IN (2,4)

insert into #tblIncompleteLiveModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_State,Module_Metadata from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 2

insert into #tblIncompleteMoocModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 3

insert into #tblIncompleteILTModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 4 and Module_State IN (2,4,3)

Insert Into #tblSPModules
 Select ma.Module_Id, 
    Incomp.Module_Type as moduleType,
 3 as modulePriority,
 ma.Completion_Due_Date AS dueDate,
 last_accessed_on
 AS lastAccessedOn,
 ma.Published_On as enrolledOn
 from #tblIncompleteSPModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where 
 ma.User_Id = @userId AND
 (
	 (
		 (
			 @excludePastDueModules = 0
			 OR
			 @excludePastDueModules = 1 AND ma.Completion_Due_Date > GETUTCDATE()
		 )
		 AND
		 (
		 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
		 ISJSON(Incomp.Module_Metadata) = 0   
		 OR 
			(
			(Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' AND LEN(Incomp.Module_Metadata) > 0)
			AND
			(
			(
			CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 1 AND 
			(
			 (CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE()) 
			  OR   
			  Incomp.Module_Due_Date >= GETUTCDATE()  
			)  
		  )  
		  OR 
			(
				JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') IS NULL 
				OR
				CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 0
			)  
		  )  
		  )  
		 ) 
	)
)

Insert Into #tblLiveModules  
Select ma.Module_Id,  
 Incomp.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (Incomp.Module_Metadata IS NOT NULL AND LEN(Incomp.Module_Metadata) > 0) AND  
  ISJSON(Incomp.Module_Metadata) > 0 AND   
  (JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') IS NOT NULL)
 )  
 THEN
 TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from #tblIncompleteLiveModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id 
 where 
 ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
 ISJSON(Incomp.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(Incomp.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(Incomp.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1) 
  OR  
    ( 
    ((Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' 
    AND LEN(Incomp.Module_Metadata) > 0)   
    AND ISJSON(Incomp.Module_Metadata) > 0)
    AND TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND Incomp.Module_State = 1 
    )  
   ))
   
Insert Into #tblMoocModules  
Select ma.Module_Id,  
    Incomp.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate, 
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from #tblIncompleteMoocModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where  
  ma.User_Id = @userId
  
Insert Into #tblILTModules 
Select cmu.Module_Id,  
     Incomp.Module_Type as moduleType, 
     1 as modulePriority,  
     CASE WHEN @excludePastDueModules = 0
	 THEN mb.Batch_Start_Date
	 ELSE mb.Batch_End_Date END as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn  
 from #tblIncompleteILTModuleDetails as Incomp
 join Classroom_Module_Users AS cmu  on Incomp.Module_Id = cmu.Module_id
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id   
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id 
  where 
	 (
		 (@excludePastDueModules = 0 
		 OR (@excludePastDueModules = 1 AND mb.Batch_End_Date > GETUTCDATE())
		 )
		 AND
		 (ma.User_Id = @userId AND  
		 (  
		  --Draft and Completed
		(cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR
		  (  
		   cmu.isSurveyAvailable = 1 AND 
		   cmu.isSurveyAttended = 0 AND  
		   cmu.Attendance_status = 'present'
		  ) 
		 ))
	 )

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME 
);  

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

INSERT INTO #allModulesToFilter
select * from #tblSPModules
union
select * from #tblLiveModules
union
select * from #tblILTModules
union
select * from #tblMoocModules

SET @totalModuleCount = (Select Count(moduleId) from #allModulesToFilter);

DECLARE @currentDateTime DATETIME;
SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
PRINT @currentDateTime	

--Applicable Filters
CREATE TABLE #applicableFilters
(
FilterSection varchar(1000),
FilterName varchar(1000),
FilterValueId int,
FilterCount int
);

--Getting applicable filters
--IF(@offSet=0 AND @rowCount>1)
--BEGIN
--Module Type FilterSection
DECLARE @countoffilter int =0;
DECLARE @tmpCount int=0;

INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
SELECT 'moduleType',moduleType,moduleType,Count(moduleId)
FROM #allModulesToFilter GROUP BY moduleType;

--ModuleProvider FilterSection
--Module Providers for mooc modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=3);--to check whether mooc filter is applicable

IF(@tmpCount>0)
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	Select DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',COUNT(mcc.MOOC_Course_ID) from MOOC_Partners as mp
	inner join MOOC_Course_Catalog as mcc on mp.Partner_Id=mcc.Partner_ID
	AND mcc.MOOC_Course_ID IN (select Module_LessonId FROM Modules where Module_Id IN  (Select moduleId from #allModulesToFilter))
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	
--Module Providers for selfpaced modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=1);
DECLARE @tblSPModulePartners table (Module_ID INT, ModuleCourseType INT);
IF(@tmpCount>0)
BEGIN
	SET @tmpCount=0;
	INSERT INTO @tblSPModulePartners
	select Module_ID,
			ModuleCourseType
			from Modules
			CROSS APPLY OPENJSON(Module_Metadata) WITH(moduleCourseType INT '$.moduleCourseType')
			WHERE Module_ID IN (SELECT moduleId from #allModulesToFilter WHERE moduleType=1)  AND moduleCourseType>100 AND Module_Metadata!='' AND LEN(Module_MetaData)>0;

	Select @tmpCount=count(*) from @tblSPModulePartners;
	IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	SELECT DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',Count(Module_ID)
	FROM MOOC_Partners as mp
	inner join @tblSPModulePartners as spm on mp.Partner_Id=spm.ModuleCourseType
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	END
END

--Skills FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT s.Skill_Name,s.Skill_Id,'skills',Count(Module_ID) FROM Skills as s
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY s.Skill_Name,s.Skill_ID;

--Due Date Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Past Due Date','dueDate',-1,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','dueDate',2,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Tomorrow','dueDate',3,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 7 days','dueDate',10,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 30 days','dueDate',11,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 90 days','dueDate',12,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 180 days','dueDate',13,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 365 days','dueDate',14,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days','dueDate',15,@tmpCount);
	SET @tmpCount=0;
	END
	
--Enrolled Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Yesterday','enrolledDate',1,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','enrolledDate',2,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 7 days','enrolledDate',4,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 30 days','enrolledDate',5,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 90 days','enrolledDate',6,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 180 days','enrolledDate',7,@tmpCount)
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 365 days','enrolledDate',8,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days ago','enrolledDate',9,@tmpCount);
	SET @tmpCount=0;
	END
SET @tmpCount=0;

--Check for in progress, not started and insert
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0);
	
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',1,@tmpCount);
		SET @tmpCount=0;
	END
	
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0);
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',0,@tmpCount);
		SET @tmpCount=0;
	END	
--END

--Filter initializations to filter out modules

--Module types
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

--Module providers
DECLARE @tblFilterModuleProviders table(Module_Provider int);
IF (@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
BEGIN
	insert into @tblFilterModuleProviders SELECT Item FROM UTIL_SplitString(@moduleProviders,',');
END

--Skill Ids
DECLARE @tblFilterSkillIds table(Skill_ID int);
IF (@skills IS NOT NULL and LEN(@skills) > 0)
BEGIN
	insert into @tblFilterSkillIds SELECT Item FROM UTIL_SplitString(@skills,',');
END

--Status
DECLARE @tblFilterStatus table(Status int);
IF (@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	insert into @tblFilterStatus SELECT Item FROM UTIL_SplitString(@status,',');
END

--Enrolled Periods
DECLARE @tblFilterEnrollPeriods table(EnrollPeriods int);
IF (@enrolledPeriods IS NOT NULL and LEN(@enrolledPeriods) > 0)
BEGIN
	insert into @tblFilterEnrollPeriods SELECT Item FROM UTIL_SplitString(@enrolledPeriods,',');
END

--Due Periods
DECLARE @tblFilterDuePeriods table(DuePeriods int);
IF (@duePeriods IS NOT NULL and LEN(@duePeriods) > 0)
BEGIN
	insert into @tblFilterDuePeriods SELECT Item FROM UTIL_SplitString(@duePeriods,',');
END

DECLARE @tblEnrolledModuleIds table(moduleId int);
DECLARE @tblDueModuleIds table(moduleId int);
DECLARE @tblModuleProviderFilterIds table(moduleId int);

--Deleting Filtered values from #allModulesToFilter
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);
IF(@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
	BEGIN
		INSERT INTO @tblModuleProviderFilterIds Select moduleId from #allModulesToFilter AS am inner join Modules as m on am.moduleId=m.Module_ID
														inner join MOOC_Course_Catalog AS mcc on mcc.MOOC_Course_ID=m.Module_LessonId
														inner join MOOC_Partners as mp on mp.Partner_ID=mcc.Partner_ID
														AND mcc.Partner_ID IN (Select Module_Provider from @tblFilterModuleProviders)
		INSERT INTO @tblModuleProviderFilterIds 
		SELECT Module_ID FROM Modules 
		WHERE  Module_ID IN (SELECT moduleId FROM #allModulesToFilter)
		AND    Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0
		AND    JSON_VALUE(Module_Metadata, '$.moduleCourseType') IN (SELECT Module_Provider FROM @tblFilterModuleProviders);
		DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblModuleProviderFilterIds);
	END

IF(@skills IS NOT NULL and LEN(@skills) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from #allModulesToFilter as m inner join Modules as mod on mod.Module_ID=m.moduleId 
														inner join Skills as s on mod.Skill_ID=s.Skill_ID
														AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	
IF(@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	IF(LEN(@status)=1)
	BEGIN
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=1)) --In Progress
			BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
																AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0));
			END
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=0)) --Not Started
		BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
															AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0));
		END
	END	
END

IF(@enrolledPeriods IS NOT NULL AND LEN(@enrolledPeriods)>0)
BEGIN
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=1)) --YESTERDAY
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=2)) --Today
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=4)) --LAST 7 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=5)) --LAST 30 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=6)) --LAST 90 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=7)) --LAST 180 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=8)) --LAST 365 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=9)) --Greater than 365 Days ago
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblEnrolledModuleIds);
END

IF(@duePeriods IS NOT NULL AND LEN(@duePeriods)>0)
BEGIN
	IF(@excludePastDueModules = 0 AND EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=2)) --Today
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=3)) --Tomorrow
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=10)) --Next 7 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND  DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=11)) --Next 30 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=12)) --Next 90 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=13)) --Next 180 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=14)) --Next 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=15)) --Greater than 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;

	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblDueModuleIds);
END

SET @filteredModulesCount = (Select Count(moduleId) from #allModulesToFilter); 
--
IF @sortColumn = 0  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules   
  union  
  Select * from #tblLiveModules 
  union  
  Select * from #tblILTModules  Order By dueDate,modulePriority ASC
  
INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn ASC ;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
END  
ELSE
BEGIN
	INSERT INTO  
	 #tblAccessibleModules  	
	  Select * from #tblSPModules
	  union  
	  Select * from #tblLiveModules  
	  union  
	  Select * from #tblILTModules  
	  union  
	  Select * from #tblMoocModules 

	--Filtering out results based on filter
	DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);
	-- Sort by Due Date  
	IF @sortColumn = 1  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	END  
END

select   
moduleId,  
moduleType,  
modulePriority,  
dueDate,  
lastAccessedOn,  
enrolledOn,  
(  
 select TOP 1  
 Module_ID as moduleId,  
 Enrollment_Type as enrollmentType,  
 Audience_Metadata as audienceMeta,  
 Participation_Log as participationLog,  
 Completion_Percentage as completionPercentage,  
 Is_Complete as isCompleted,  
 Completion_Due_Date as completionDueDate,  
 Published_On as publishedDate,  
 Updated_On as updatedOn  
 from Module_Audiences where Module_Id = moduleId and User_Id = @userId  
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleAudienceJSON,  
(  
 select TOP 1  
 Module_Type as moduleType,  
 Module_LessonId as lessonId,  
 Module_ID as moduleId,  
 Module_Name as name,  
 Module_Activity_Count as activityCount,  
 Module_Metadata as metaInformation,  
 Module_Due_Date as moduleDueDate,  
 Module_State as state,  
 Skill_ID as skillId,  
 Module_Description as description,  
 Module_Auto_Publish as autoPublish,  
 Allow_Self_Enrollment as allowSelfEnrollment,
 Module_Image_URL as imageUrl  
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 mpq.Prerequesite_Module_Id as PrerequesiteModuleId,  
 mpq.Module_Id as ModuleId,
 m.Module_Name as name,
 ma.Is_Complete as isComplete
 from Module_Prerequisites mpq
 JOIN Modules m on mpq.Prerequesite_Module_Id = m.Module_ID
 LEFT JOIN Module_Audiences ma on mpq.Prerequesite_Module_Id = ma.Module_ID and ma.User_Id = @userId
 where mpq.Module_Id = moduleId
 FOR JSON PATH  
) as modulePrerequisitesJSON,  
(  
 select  
 Module_Activities_Mapping.Activity_ID as activityId,  
 cast  
 (  
 case   
 when exists (select 1 from Learner_Activity_Completion where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = @userId and Is_Complete = 1) then 1  
 else 0  
 end  
 as bit) as isConsumed,  
 Activity_Type_ID as activityType  
 from Module_Activities_Mapping inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID  
 where Module_Id = moduleId   
 FOR JSON PATH  
) as activitiesJSON,  
(  
 select TOP 1  
 Program_Id as programId,  
 Skill_Name as name  
 from Modules inner join Skills on Modules.Skill_Id = Skills.Skill_Id  
 where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleSkillJSON  
from #tblFinalResult ORDER BY Id  

SELECT * FROM #applicableFilters;
END    
GO
---- End of Script 7


IF OBJECT_ID ('User_Meta_Data_Archive', 'U') IS NULL
BEGIN
select top 0 * into User_Meta_Data_Archive from User_Meta_Data

ALTER TABLE User_Meta_Data_Archive add Archived_On DATETIME
END

GO

IF OBJECT_ID ('Skill_Users_Mapping_Archive', 'U') IS NULL
BEGIN
select top 0 * into Skill_Users_Mapping_Archive from Skill_Users_Mapping

ALTER TABLE Skill_Users_Mapping_Archive add Archived_On DATETIME
END

GO

IF OBJECT_ID ('Journey_User_Summary_Archive', 'U') IS NULL
BEGIN
select top 0 * into Journey_User_Summary_Archive from Journey_User_Summary

ALTER TABLE Journey_User_Summary_Archive add Archived_On DATETIME
END

GO

IF COL_LENGTH('Users', 'Is_Archived') IS NULL
BEGIN
	ALTER TABLE Users 
    ADD Is_Archived BIT NULL
END

GO

IF COL_LENGTH('Users_DELETED', 'Is_Archived') IS NULL
BEGIN
	ALTER TABLE Users_DELETED 
    ADD Is_Archived BIT NULL
END
GO










---- End of Script 8


CREATE OR ALTER PROCEDURE [dbo].[ArchiveUser]
@userId INT
AS

BEGIN

DECLARE @now datetime = GETUTCDATE();

BEGIN TRY
 
BEGIN TRANSACTION

        INSERT INTO Module_Audiences_Archive
                ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On, Started_On, Last_Accessed_On, Average_Score,Archival_Type )
        SELECT Module_Audiences.Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now, Started_On, Last_Accessed_On, Average_Score, 2 -- Module-Archival
        FROM Module_Audiences
        where User_Id = @userId

        -- Participant_Activity_Engagement_Analytics
        INSERT INTO Participant_Activity_Engagement_Analytics_Archive
				 ( Participant_Id, Participant_Session_Id, Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, Updated_On,Archived_On )
			SELECT Participant_Id, Participant_Session_Id, Participant_Activity_Engagement_Analytics.Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata,Updated_On, @now
        FROM  Participant_Activity_Engagement_Analytics
        Where Participant_Id = @userId

        DELETE Participant_Activity_Engagement_Analytics
        FROM  Participant_Activity_Engagement_Analytics
        where Participant_Id = @userId

        -- Learner_Activity_Completion
        INSERT INTO Learner_Activity_Completion_Archive
				 ( Activity_Id, User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent, Updated_On, Archived_On )
			SELECT Learner_Activity_Completion.Activity_Id, Learner_Activity_Completion.User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent,Updated_On,  @now
        FROM  Learner_Activity_Completion
        where User_Id = @userId

        DELETE Learner_Activity_Completion
        FROM  Learner_Activity_Completion
        where User_Id = @userId

        -- Learner_Activity_Analytics
        INSERT INTO Learner_Activity_Analytics_Archive
                ( Analytics_Id, User_Id, Activity_Id, Start_Time, End_Time, Meta_Data, Is_Accessed_Online, Updated_On, Archived_On )
        SELECT Analytics_Id, Learner_Activity_Analytics.User_Id, Learner_Activity_Analytics.Activity_Id, Start_Time, End_Time, Meta_Data, Is_Accessed_Online, Updated_On, @now
        FROM  Learner_Activity_Analytics
        where User_Id = @userId

        DELETE Learner_Activity_Analytics
        FROM  Learner_Activity_Analytics
        where User_Id = @userId

        -- Learner_Module_Summary
        INSERT INTO Learner_Module_Summary_Archive
				 ( Module_Id, User_Id, Completed_Activities, Updated_On, Archived_On )
			SELECT Learner_Module_Summary.Module_Id, Learner_Module_Summary.User_Id, Completed_Activities,Updated_On, @now
        FROM  Learner_Module_Summary
        where User_Id = @userId

        DELETE Learner_Module_Summary
        FROM  Learner_Module_Summary
        where User_Id = @userId

        -- Quiz_Participants
        INSERT INTO Quiz_Participants_Archive
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, @now, Timespent
        FROM  Quiz_Participants
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participants
        FROM  Quiz_Participants
        WHERE Participant_User_Id = @userId 

        -- Quiz_Participant_Answers
        INSERT INTO Quiz_Participant_Answers_Archive
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On,Archived_On, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings,Updated_On, @now, Participant_Answer_Data
        FROM  Quiz_Participant_Answers
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participant_Answers
        FROM  Quiz_Participant_Answers
        WHERE Participant_User_Id = @userId 

        -- Quiz_Participants_Past_Attempts 
        INSERT INTO Quiz_Participants_Past_Attempts_Archive
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent, Attempt_Number )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status,Updated_On, @now, Timespent, Attempt_Number
        FROM  Quiz_Participants_Past_Attempts
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participants_Past_Attempts
        FROM  Quiz_Participants_Past_Attempts
        WHERE Participant_User_Id = @userId 

        -- Quiz_Participant_Answers_Past_Attempts
        INSERT INTO Quiz_Participant_Answers_Past_Attempts_Archive
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On,Archived_On, Attempt_Number, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings,Updated_On, @now, Attempt_Number, Participant_Answer_Data
        FROM  Quiz_Participant_Answers_Past_Attempts
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participant_Answers_Past_Attempts
        FROM  Quiz_Participant_Answers_Past_Attempts
        WHERE Participant_User_Id = @userId 

        -- Question_User_Responses 
        INSERT INTO Question_User_Responses_Archive
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On,Archived_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData,Question_User_Responses.Updated_On, @now
        FROM  Question_User_Responses
        WHERE Question_User_Responses.User_Id = @userId

        DELETE Question_User_Responses
        FROM  Question_User_Responses
        WHERE Question_User_Responses.User_Id = @userId

        -- Assignment_Participants
        INSERT INTO Assignment_Participants_Archive
				 ( Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On,Archived_On )
			SELECT Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On,@now
        FROM Assignment_Participants
        WHERE Participant_User_Id = @userId 

        DELETE Assignment_Participants
        FROM Assignment_Participants
        WHERE Participant_User_Id = @userId 


        -- User_Certificates
        INSERT INTO User_Certificates_Archive
				 ( User_Certificate_Id, User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, Updated_On,Archived_On, MetaData, Certificate_PDF_Url )
			SELECT User_Certificate_Id, User_Certificates.User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until,Updated_On, @now, MetaData, Certificate_PDF_Url
        FROM User_Certificates
        WHERE User_Id = @userId

        DELETE User_Certificates
        FROM User_Certificates
        WHERE User_Id = @userId





        DELETE ma from Module_Audiences ma where User_Id = @userId



        INSERT INTO Journey_User_Module_Sequencing_Archive
        (Journey_Module_Key,Journey_Id,User_Id,Module_Start_Date,Module_End_Date,Updated_On,MetaData,Archived_On)
        SELECT Journey_User_Module_Sequencing.Journey_Module_Key,Journey_User_Module_Sequencing.Journey_Id,User_Id,Module_Start_Date,Module_End_Date,Journey_User_Module_Sequencing.Updated_On,MetaData,@now from Journey_User_Module_Sequencing 
        where User_Id = @userId

        DELETE jums from Journey_User_Module_Sequencing jums
        where User_Id = @userId

        INSERT INTO Activity_View_Log_Archive 
                (Activity_Id,User_Id,Allowed_View_Count,Updated_On,Archived_On)
        SELECT Activity_View_Log.Activity_Id,User_Id,Allowed_View_Count,Updated_On, @now
        FROM Activity_View_Log
        where User_Id = @userId

        DELETE Activity_View_Log
        FROM Activity_View_Log
        where User_Id = @userId

        -- Leaderboard log --
        INSERT INTO [dbo].[Leaderboard_Log_Archive]
        ([User_Id],[Event_Identifier],[Event_Date],[Event_Entity_Id],[Points_Earned],[Points_MetaData],[Updated_On],[Skill_Id],[Archived_On])
        SELECT [User_Id],[Event_Identifier],[Event_Date],[Event_Entity_Id],[Points_Earned],[Points_MetaData],[Updated_On],[Skill_Id],@now
        FROM [dbo].[Leaderboard_Log]
        where User_Id = @userId

        DELETE FROM Leaderboard_Log where User_Id = @userId

        INSERT INTO [dbo].[User_Meta_Data_Archive]
        ([User_Id],[Field_Id],[Field_Value],[Updated_On],[Archived_On])
        SELECT [User_Id],[Field_Id],[Field_Value],[Updated_On],@now
        FROM [dbo].[User_Meta_Data]
        where User_Id = @userId

        DELETE FROM User_Meta_Data where User_Id = @userId

		INSERT INTO [dbo].[Skill_Users_Mapping_Archive]
        ([Skill_ID],[User_Id],[User_Context_Id],[Is_User_Self_Enrolled],[Updated_On]
           ,[Skill_User_Role_Name],[Current_Competency_Level],[Current_Skill_Score]
           ,[Previous_Skill_Score],[Skill_Score_Updated_On],[Archived_On])
		SELECT [Skill_ID],[User_Id],[User_Context_Id],[Is_User_Self_Enrolled]
		,[Updated_On],[Skill_User_Role_Name],[Current_Competency_Level]
		,[Current_Skill_Score],[Previous_Skill_Score],[Skill_Score_Updated_On],@now
		FROM [dbo].[Skill_Users_Mapping]
		where User_Id = @userId

		DELETE FROM [Skill_Users_Mapping] where User_Id = @userId

		INSERT INTO [dbo].[Journey_User_Summary_Archive]
        ([Journey_Id],[User_Id],[Learning_Items_Assigned],[Learning_Items_Completed]
		  ,[Learning_Items_Count],[Is_Complete],[Archived_On])
		SELECT [Journey_Id],[User_Id],[Learning_Items_Assigned]
		,[Learning_Items_Completed],[Learning_Items_Count],[Is_Complete],@now
		FROM [dbo].[Journey_User_Summary]
		where User_Id = @userId

		DELETE FROM [Journey_User_Summary] where User_Id = @userId

        DELETE FROM UDF_Summary where User_Id = @userId

        UPDATE Users set Is_Archived = 1,Updated_On = GETUTCDATE() where User_Id = @userId


        
       COMMIT TRANSACTION;

END TRY

BEGIN CATCH 

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW


END CATCH
END

GO
---- End of Script 9


CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null,
@excludePastDueModules BIT = 0
AS  
  
BEGIN  
  
--DROP TABLE IF EXISTS #tblSPModules
--DROP TABLE IF EXISTS #tblLiveModules
--DROP TABLE IF EXISTS #tblILTModules
--DROP TABLE IF EXISTS #tblMoocModules
--DROP TABLE IF EXISTS #tblAccessibleModules
--DROP TABLE IF EXISTS #tblDefaultSorted
--DROP TABLE IF EXISTS #tblFinalResult
--DROP TABLE IF EXISTS #allModulesToFilter
--DROP TABLE IF EXISTS #applicableFilters
--DROP TABLE IF EXISTS #FilteredSkillIds
--DROP TABLE IF EXISTS #tblIncompleteModuleIds
--DROP TABLE IF EXISTS #tblIncompleteSPModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteLiveModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteMoocModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteILTModuleDetails

create table #tblIncompleteModuleIds
(
	Module_Id int
)

create table #tblIncompleteSPModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_Metadata nvarchar(max),
	Module_Due_Date datetime
)

create table #tblIncompleteLiveModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_State int,
	Module_Metadata nvarchar(max)
)

create table #tblIncompleteMoocModuleDetails
(
	Module_Id int,
	Module_Type int
)

create table #tblIncompleteILTModuleDetails
(
	Module_Id int,
	Module_Type int
)

CREATE TABLE #tblAccessibleModules  
(  
 moduleId INT,
 moduleType INT,
 modulePriority INT, -- 1 - ILT, 2 - Live, 3 - SP, 4 - MOOC  
 dueDate DATETIME,
 lastAccessedOn DATETIME, 
 enrolledOn DATETIME  
);  

CREATE TABLE #tblSPModules 
(  
 moduleId INT,
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #tblLiveModules  
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME, 
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

CREATE TABLE #tblILTModules  
( 
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);

CREATE TABLE #tblMoocModules  
(  
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #FilteredSkillIds  
(  
	Skill_Id INT 
)

insert into #tblIncompleteModuleIds
select Module_Id from Module_Audiences where User_Id = @userId and Is_Complete = 0

-- All SkillIds or if @forSkills is provided only @forSkills or if @excludeSkills is provided SkillIds excluding @excludeSkills from either all skills or @forSkills will be inserted below.

insert into #FilteredSkillIds
select Skill_Id from Skills
LEFT JOIN
(
	select value as forSkillId from STRING_SPLIT(@forSkills,',')
)forSkills ON Skills.Skill_Id = forSkills.forSkillId
LEFT JOIN
(
	select value as excludeSkillId  from STRING_SPLIT(@excludeSkills,',')
)excludeSkills on Skills.Skill_Id = excludeSkills.excludeSkillId
where (@forSkills is null or forSkillId is not null) and (@excludeSkills is null or excludeSkillId is null)

insert into #tblIncompleteSPModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_Metadata,Module_Due_Date from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 1 and Module_State IN (2,4)

insert into #tblIncompleteLiveModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_State,Module_Metadata from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 2

insert into #tblIncompleteMoocModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 3

insert into #tblIncompleteILTModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 4 and Module_State IN (2,4,3)

Insert Into #tblSPModules
 Select ma.Module_Id, 
    Incomp.Module_Type as moduleType,
 3 as modulePriority,
 ma.Completion_Due_Date AS dueDate,
 last_accessed_on
 AS lastAccessedOn,
 ma.Published_On as enrolledOn
 from #tblIncompleteSPModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where 
 ma.User_Id = @userId AND
 (
	 (
		 (
			 @excludePastDueModules = 0
			 OR
			 @excludePastDueModules = 1 AND ma.Completion_Due_Date > GETUTCDATE()
		 )
		 AND
		 (
		 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
		 ISJSON(Incomp.Module_Metadata) = 0   
		 OR 
			(
			(Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' AND LEN(Incomp.Module_Metadata) > 0)
			AND
			(
			(
			CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 1 AND 
			(
			 (CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE()) 
			  OR   
			  Incomp.Module_Due_Date >= GETUTCDATE()  
			)  
		  )  
		  OR 
			(
				JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') IS NULL 
				OR
				CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 0
			)  
		  )  
		  )  
		 ) 
	)
)

Insert Into #tblLiveModules  
Select ma.Module_Id,  
 Incomp.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (Incomp.Module_Metadata IS NOT NULL AND LEN(Incomp.Module_Metadata) > 0) AND  
  ISJSON(Incomp.Module_Metadata) > 0 AND   
  (JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') IS NOT NULL)
 )  
 THEN
 TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from #tblIncompleteLiveModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id 
 where 
 ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
 ISJSON(Incomp.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(Incomp.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(Incomp.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1) 
  OR  
    ( 
    ((Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' 
    AND LEN(Incomp.Module_Metadata) > 0)   
    AND ISJSON(Incomp.Module_Metadata) > 0)
    AND TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND Incomp.Module_State = 1 
    )  
   ))
   
Insert Into #tblMoocModules  
Select ma.Module_Id,  
    Incomp.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate, 
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from #tblIncompleteMoocModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where  
  ma.User_Id = @userId
  
Insert Into #tblILTModules 
Select cmu.Module_Id,  
     Incomp.Module_Type as moduleType, 
     1 as modulePriority,  
     CASE WHEN @excludePastDueModules = 0
	 THEN mb.Batch_Start_Date
	 ELSE mb.Batch_End_Date END as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn  
 from #tblIncompleteILTModuleDetails as Incomp
 join Classroom_Module_Users AS cmu  on Incomp.Module_Id = cmu.Module_id
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id   
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id 
  where 
	 (
		 (@excludePastDueModules = 0 
		 OR (@excludePastDueModules = 1 AND mb.Batch_End_Date > GETUTCDATE())
		 )
		 AND
		 (ma.User_Id = @userId AND  
		 (  
		  --Draft and Completed
		(cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR
		  (  
		   cmu.isSurveyAvailable = 1 AND 
		   cmu.isSurveyAttended = 0 AND  
		   cmu.Attendance_status = 'present'
		  ) 
		 ))
	 )

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME 
);  

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

INSERT INTO #allModulesToFilter
select * from #tblSPModules
union
select * from #tblLiveModules
union
select * from #tblILTModules
union
select * from #tblMoocModules

SET @totalModuleCount = (Select Count(moduleId) from #allModulesToFilter);

DECLARE @currentDateTime DATETIME;
SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
PRINT @currentDateTime	

--Applicable Filters
CREATE TABLE #applicableFilters
(
FilterSection varchar(1000),
FilterName varchar(1000),
FilterValueId int,
FilterCount int
);

--Getting applicable filters
--IF(@offSet=0 AND @rowCount>1)
--BEGIN
--Module Type FilterSection
DECLARE @countoffilter int =0;
DECLARE @tmpCount int=0;

INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
SELECT 'moduleType',moduleType,moduleType,Count(moduleId)
FROM #allModulesToFilter GROUP BY moduleType;

--ModuleProvider FilterSection
--Module Providers for mooc modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=3);--to check whether mooc filter is applicable

IF(@tmpCount>0)
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	Select DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',COUNT(mcc.MOOC_Course_ID) from MOOC_Partners as mp
	inner join MOOC_Course_Catalog as mcc on mp.Partner_Id=mcc.Partner_ID
	AND mcc.MOOC_Course_ID IN (select Module_LessonId FROM Modules where Module_Id IN  (Select moduleId from #allModulesToFilter))
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	
--Module Providers for selfpaced modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=1);
DECLARE @tblSPModulePartners table (Module_ID INT, ModuleCourseType INT);
IF(@tmpCount>0)
BEGIN
	SET @tmpCount=0;
	INSERT INTO @tblSPModulePartners
	select Module_ID,
			ModuleCourseType
			from Modules
			CROSS APPLY OPENJSON(Module_Metadata) WITH(moduleCourseType INT '$.moduleCourseType')
			WHERE Module_ID IN (SELECT moduleId from #allModulesToFilter WHERE moduleType=1)  AND moduleCourseType>100 AND Module_Metadata!='' AND LEN(Module_MetaData)>0;

	Select @tmpCount=count(*) from @tblSPModulePartners;
	IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	SELECT DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',Count(Module_ID)
	FROM MOOC_Partners as mp
	inner join @tblSPModulePartners as spm on mp.Partner_Id=spm.ModuleCourseType
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	END
END

--Skills FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT s.Skill_Name,s.Skill_Id,'skills',Count(Module_ID) FROM Skills as s
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY s.Skill_Name,s.Skill_ID;

--Due Date Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Past Due Date','dueDate',-1,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','dueDate',2,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Tomorrow','dueDate',3,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 7 days','dueDate',10,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 30 days','dueDate',11,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 90 days','dueDate',12,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 180 days','dueDate',13,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 365 days','dueDate',14,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days','dueDate',15,@tmpCount);
	SET @tmpCount=0;
	END
	
--Enrolled Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Yesterday','enrolledDate',1,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','enrolledDate',2,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 7 days','enrolledDate',4,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 30 days','enrolledDate',5,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 90 days','enrolledDate',6,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 180 days','enrolledDate',7,@tmpCount)
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 365 days','enrolledDate',8,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days ago','enrolledDate',9,@tmpCount);
	SET @tmpCount=0;
	END
SET @tmpCount=0;

--Check for in progress, not started and insert
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0);
	
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',1,@tmpCount);
		SET @tmpCount=0;
	END
	
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0);
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',0,@tmpCount);
		SET @tmpCount=0;
	END	
--END

--Filter initializations to filter out modules

--Module types
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

--Module providers
DECLARE @tblFilterModuleProviders table(Module_Provider int);
IF (@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
BEGIN
	insert into @tblFilterModuleProviders SELECT Item FROM UTIL_SplitString(@moduleProviders,',');
END

--Skill Ids
DECLARE @tblFilterSkillIds table(Skill_ID int);
IF (@skills IS NOT NULL and LEN(@skills) > 0)
BEGIN
	insert into @tblFilterSkillIds SELECT Item FROM UTIL_SplitString(@skills,',');
END

--Status
DECLARE @tblFilterStatus table(Status int);
IF (@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	insert into @tblFilterStatus SELECT Item FROM UTIL_SplitString(@status,',');
END

--Enrolled Periods
DECLARE @tblFilterEnrollPeriods table(EnrollPeriods int);
IF (@enrolledPeriods IS NOT NULL and LEN(@enrolledPeriods) > 0)
BEGIN
	insert into @tblFilterEnrollPeriods SELECT Item FROM UTIL_SplitString(@enrolledPeriods,',');
END

--Due Periods
DECLARE @tblFilterDuePeriods table(DuePeriods int);
IF (@duePeriods IS NOT NULL and LEN(@duePeriods) > 0)
BEGIN
	insert into @tblFilterDuePeriods SELECT Item FROM UTIL_SplitString(@duePeriods,',');
END

DECLARE @tblEnrolledModuleIds table(moduleId int);
DECLARE @tblDueModuleIds table(moduleId int);
DECLARE @tblModuleProviderFilterIds table(moduleId int);

--Deleting Filtered values from #allModulesToFilter
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);
IF(@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
	BEGIN
		INSERT INTO @tblModuleProviderFilterIds Select moduleId from #allModulesToFilter AS am inner join Modules as m on am.moduleId=m.Module_ID
														inner join MOOC_Course_Catalog AS mcc on mcc.MOOC_Course_ID=m.Module_LessonId
														inner join MOOC_Partners as mp on mp.Partner_ID=mcc.Partner_ID
														AND mcc.Partner_ID IN (Select Module_Provider from @tblFilterModuleProviders)
		INSERT INTO @tblModuleProviderFilterIds 
		SELECT Module_ID FROM Modules 
		WHERE  Module_ID IN (SELECT moduleId FROM #allModulesToFilter)
		AND    Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0
		AND    JSON_VALUE(Module_Metadata, '$.moduleCourseType') IN (SELECT Module_Provider FROM @tblFilterModuleProviders);
		DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblModuleProviderFilterIds);
	END

IF(@skills IS NOT NULL and LEN(@skills) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from #allModulesToFilter as m inner join Modules as mod on mod.Module_ID=m.moduleId 
														inner join Skills as s on mod.Skill_ID=s.Skill_ID
														AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	
IF(@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	IF(LEN(@status)=1)
	BEGIN
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=1)) --In Progress
			BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
																AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0));
			END
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=0)) --Not Started
		BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
															AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0));
		END
	END	
END

IF(@enrolledPeriods IS NOT NULL AND LEN(@enrolledPeriods)>0)
BEGIN
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=1)) --YESTERDAY
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=2)) --Today
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=4)) --LAST 7 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=5)) --LAST 30 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=6)) --LAST 90 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=7)) --LAST 180 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=8)) --LAST 365 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=9)) --Greater than 365 Days ago
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblEnrolledModuleIds);
END

IF(@duePeriods IS NOT NULL AND LEN(@duePeriods)>0)
BEGIN
	IF(@excludePastDueModules = 0 AND EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=2)) --Today
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=3)) --Tomorrow
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=10)) --Next 7 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND  DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=11)) --Next 30 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=12)) --Next 90 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=13)) --Next 180 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=14)) --Next 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=15)) --Greater than 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;

	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblDueModuleIds);
END

SET @filteredModulesCount = (Select Count(moduleId) from #allModulesToFilter); 
--
IF @sortColumn = 0  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules   
  union  
  Select * from #tblLiveModules 
  union  
  Select * from #tblILTModules  Order By dueDate,modulePriority ASC
  
INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn ASC ;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
END  
ELSE
BEGIN
	INSERT INTO  
	 #tblAccessibleModules  	
	  Select * from #tblSPModules
	  union  
	  Select * from #tblLiveModules  
	  union  
	  Select * from #tblILTModules  
	  union  
	  Select * from #tblMoocModules 

	--Filtering out results based on filter
	DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);
	-- Sort by Due Date  
	IF @sortColumn = 1  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	END  
END

select   
moduleId,  
moduleType,  
modulePriority,  
dueDate,  
lastAccessedOn,  
enrolledOn,  
(  
 select TOP 1  
 Module_ID as moduleId,  
 Enrollment_Type as enrollmentType,  
 Audience_Metadata as audienceMeta,  
 Participation_Log as participationLog,  
 Completion_Percentage as completionPercentage,  
 Is_Complete as isCompleted,  
 Completion_Due_Date as completionDueDate,  
 Published_On as publishedDate,  
 Updated_On as updatedOn  
 from Module_Audiences where Module_Id = moduleId and User_Id = @userId  
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleAudienceJSON,  
(  
 select TOP 1  
 Module_Type as moduleType,  
 Module_LessonId as lessonId,  
 Module_ID as moduleId,  
 Module_Name as name,  
 Module_Activity_Count as activityCount,  
 Module_Metadata as metaInformation,  
 Module_Due_Date as moduleDueDate,  
 Module_State as state,  
 Skill_ID as skillId,  
 Module_Description as description,  
 Module_Auto_Publish as autoPublish,  
 Allow_Self_Enrollment as allowSelfEnrollment,
 Module_Image_URL as imageUrl  
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 mpq.Prerequesite_Module_Id as PrerequesiteModuleId,  
 mpq.Module_Id as ModuleId,
 m.Module_Name as name,
 ma.Is_Complete as isComplete
 from Module_Prerequisites mpq
 JOIN Modules m on mpq.Prerequesite_Module_Id = m.Module_ID
 LEFT JOIN Module_Audiences ma on mpq.Prerequesite_Module_Id = ma.Module_ID and ma.User_Id = @userId
 where mpq.Module_Id = moduleId
 FOR JSON PATH  
) as modulePrerequisitesJSON,  
(  
 select  
 Module_Activities_Mapping.Activity_ID as activityId,  
 cast  
 (  
 case   
 when exists (select 1 from Learner_Activity_Completion where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = @userId and Is_Complete = 1) then 1  
 else 0  
 end  
 as bit) as isConsumed,  
 Activity_Type_ID as activityType  
 from Module_Activities_Mapping inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID  
 where Module_Id = moduleId   
 FOR JSON PATH  
) as activitiesJSON,  
(  
 select TOP 1  
 Program_Id as programId,  
 Skill_Name as name  
 from Modules inner join Skills on Modules.Skill_Id = Skills.Skill_Id  
 where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleSkillJSON  
from #tblFinalResult ORDER BY Id  

SELECT * FROM #applicableFilters;
END    
GO
---- End of Script 10


CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null,
@excludePastDueModules BIT = 0
AS  
  
BEGIN  
  
--DROP TABLE IF EXISTS #tblSPModules
--DROP TABLE IF EXISTS #tblLiveModules
--DROP TABLE IF EXISTS #tblILTModules
--DROP TABLE IF EXISTS #tblMoocModules
--DROP TABLE IF EXISTS #tblAccessibleModules
--DROP TABLE IF EXISTS #tblDefaultSorted
--DROP TABLE IF EXISTS #tblFinalResult
--DROP TABLE IF EXISTS #allModulesToFilter
--DROP TABLE IF EXISTS #applicableFilters
--DROP TABLE IF EXISTS #FilteredSkillIds
--DROP TABLE IF EXISTS #tblIncompleteModuleIds
--DROP TABLE IF EXISTS #tblIncompleteSPModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteLiveModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteMoocModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteILTModuleDetails

create table #tblIncompleteModuleIds
(
	Module_Id int
)

create table #tblIncompleteSPModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_Metadata nvarchar(max),
	Module_Due_Date datetime
)

create table #tblIncompleteLiveModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_State int,
	Module_Metadata nvarchar(max)
)

create table #tblIncompleteMoocModuleDetails
(
	Module_Id int,
	Module_Type int
)

create table #tblIncompleteILTModuleDetails
(
	Module_Id int,
	Module_Type int
)

CREATE TABLE #tblAccessibleModules  
(  
 moduleId INT,
 moduleType INT,
 modulePriority INT, -- 1 - ILT, 2 - Live, 3 - SP, 4 - MOOC  
 dueDate DATETIME,
 lastAccessedOn DATETIME, 
 enrolledOn DATETIME  
);  

CREATE TABLE #tblSPModules 
(  
 moduleId INT,
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #tblLiveModules  
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME, 
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

CREATE TABLE #tblILTModules  
( 
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);

CREATE TABLE #tblMoocModules  
(  
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #FilteredSkillIds  
(  
	Skill_Id INT 
)

insert into #tblIncompleteModuleIds
select Module_Id from Module_Audiences where User_Id = @userId and Is_Complete = 0

-- All SkillIds or if @forSkills is provided only @forSkills or if @excludeSkills is provided SkillIds excluding @excludeSkills from either all skills or @forSkills will be inserted below.

insert into #FilteredSkillIds
select Skill_Id from Skills
LEFT JOIN
(
	select value as forSkillId from STRING_SPLIT(@forSkills,',')
)forSkills ON Skills.Skill_Id = forSkills.forSkillId
LEFT JOIN
(
	select value as excludeSkillId  from STRING_SPLIT(@excludeSkills,',')
)excludeSkills on Skills.Skill_Id = excludeSkills.excludeSkillId
where (@forSkills is null or forSkillId is not null) and (@excludeSkills is null or excludeSkillId is null)

insert into #tblIncompleteSPModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_Metadata,Module_Due_Date from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 1 and Module_State IN (2,4)

insert into #tblIncompleteLiveModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_State,Module_Metadata from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 2

insert into #tblIncompleteMoocModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 3

insert into #tblIncompleteILTModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 4 and Module_State IN (2,4,3)

Insert Into #tblSPModules
 Select ma.Module_Id, 
    Incomp.Module_Type as moduleType,
 3 as modulePriority,
 ma.Completion_Due_Date AS dueDate,
 last_accessed_on
 AS lastAccessedOn,
 ma.Published_On as enrolledOn
 from #tblIncompleteSPModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where 
 ma.User_Id = @userId AND
 (
	 (
		 (
			 @excludePastDueModules = 0
			 OR
			 @excludePastDueModules = 1 AND ma.Completion_Due_Date > GETUTCDATE()
		 )
		 AND
		 (
		 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
		 ISJSON(Incomp.Module_Metadata) = 0   
		 OR 
			(
			(Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' AND LEN(Incomp.Module_Metadata) > 0)
			AND
			(
			(
			CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 1 AND 
			(
			 (CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE()) 
			  OR   
			  Incomp.Module_Due_Date >= GETUTCDATE()  
			)  
		  )  
		  OR 
			(
				JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') IS NULL 
				OR
				CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 0
			)  
		  )  
		  )  
		 ) 
	)
)

Insert Into #tblLiveModules  
Select ma.Module_Id,  
 Incomp.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (Incomp.Module_Metadata IS NOT NULL AND LEN(Incomp.Module_Metadata) > 0) AND  
  ISJSON(Incomp.Module_Metadata) > 0 AND   
  (JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') IS NOT NULL)
 )  
 THEN
 TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from #tblIncompleteLiveModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id 
 where 
 ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
 ISJSON(Incomp.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(Incomp.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(Incomp.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1) 
  OR  
    ( 
    ((Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' 
    AND LEN(Incomp.Module_Metadata) > 0)   
    AND ISJSON(Incomp.Module_Metadata) > 0)
    AND TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND Incomp.Module_State = 1 
    )  
   ))
   
Insert Into #tblMoocModules  
Select ma.Module_Id,  
    Incomp.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate, 
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from #tblIncompleteMoocModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where  
  ma.User_Id = @userId
  
Insert Into #tblILTModules 
Select cmu.Module_Id,  
     Incomp.Module_Type as moduleType, 
     1 as modulePriority,  
     CASE WHEN @excludePastDueModules = 0
	 THEN mb.Batch_Start_Date
	 ELSE mb.Batch_End_Date END as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn  
 from #tblIncompleteILTModuleDetails as Incomp
 join Classroom_Module_Users AS cmu  on Incomp.Module_Id = cmu.Module_id
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id   
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id 
  where 
	 (
		 (@excludePastDueModules = 0 
		 OR (@excludePastDueModules = 1 AND mb.Batch_End_Date > GETUTCDATE())
		 )
		 AND
		 (ma.User_Id = @userId AND  
		 (  
		  --Draft and Completed
		(cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR
		  (  
		   cmu.isSurveyAvailable = 1 AND 
		   cmu.isSurveyAttended = 0 AND  
		   cmu.Attendance_status = 'present'
		  ) 
		 ))
	 )

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME 
);  

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

INSERT INTO #allModulesToFilter
select * from #tblSPModules
union
select * from #tblLiveModules
union
select * from #tblILTModules
union
select * from #tblMoocModules

SET @totalModuleCount = (Select Count(moduleId) from #allModulesToFilter);

DECLARE @currentDateTime DATETIME;
SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
PRINT @currentDateTime	

--Applicable Filters
CREATE TABLE #applicableFilters
(
FilterSection varchar(1000),
FilterName varchar(1000),
FilterValueId int,
FilterCount int
);

--Getting applicable filters
--IF(@offSet=0 AND @rowCount>1)
--BEGIN
--Module Type FilterSection
DECLARE @countoffilter int =0;
DECLARE @tmpCount int=0;

INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
SELECT 'moduleType',moduleType,moduleType,Count(moduleId)
FROM #allModulesToFilter GROUP BY moduleType;

--ModuleProvider FilterSection
--Module Providers for mooc modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=3);--to check whether mooc filter is applicable

IF(@tmpCount>0)
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	Select DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',COUNT(mcc.MOOC_Course_ID) from MOOC_Partners as mp
	inner join MOOC_Course_Catalog as mcc on mp.Partner_Id=mcc.Partner_ID
	AND mcc.MOOC_Course_ID IN (select Module_LessonId FROM Modules where Module_Id IN  (Select moduleId from #allModulesToFilter))
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	
--Module Providers for selfpaced modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=1);
DECLARE @tblSPModulePartners table (Module_ID INT, ModuleCourseType INT);
IF(@tmpCount>0)
BEGIN
	SET @tmpCount=0;
	INSERT INTO @tblSPModulePartners
	select Module_ID,
			ModuleCourseType
			from Modules
			CROSS APPLY OPENJSON(Module_Metadata) WITH(moduleCourseType INT '$.moduleCourseType')
			WHERE Module_ID IN (SELECT moduleId from #allModulesToFilter WHERE moduleType=1)  AND moduleCourseType>100 AND Module_Metadata!='' AND LEN(Module_MetaData)>0;

	Select @tmpCount=count(*) from @tblSPModulePartners;
	IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	SELECT DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',Count(Module_ID)
	FROM MOOC_Partners as mp
	inner join @tblSPModulePartners as spm on mp.Partner_Id=spm.ModuleCourseType
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	END
END

--Skills FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT s.Skill_Name,s.Skill_Id,'skills',Count(Module_ID) FROM Skills as s
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY s.Skill_Name,s.Skill_ID;

--Due Date Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Past Due Date','dueDate',-1,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','dueDate',2,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Tomorrow','dueDate',3,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 7 days','dueDate',10,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 30 days','dueDate',11,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 90 days','dueDate',12,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 180 days','dueDate',13,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 365 days','dueDate',14,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days','dueDate',15,@tmpCount);
	SET @tmpCount=0;
	END
	
--Enrolled Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Yesterday','enrolledDate',1,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','enrolledDate',2,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 7 days','enrolledDate',4,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 30 days','enrolledDate',5,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 90 days','enrolledDate',6,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 180 days','enrolledDate',7,@tmpCount)
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 365 days','enrolledDate',8,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days ago','enrolledDate',9,@tmpCount);
	SET @tmpCount=0;
	END
SET @tmpCount=0;

--Check for in progress, not started and insert
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0);
	
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',1,@tmpCount);
		SET @tmpCount=0;
	END
	
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0);
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',0,@tmpCount);
		SET @tmpCount=0;
	END	
--END

--Filter initializations to filter out modules

--Module types
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

--Module providers
DECLARE @tblFilterModuleProviders table(Module_Provider int);
IF (@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
BEGIN
	insert into @tblFilterModuleProviders SELECT Item FROM UTIL_SplitString(@moduleProviders,',');
END

--Skill Ids
DECLARE @tblFilterSkillIds table(Skill_ID int);
IF (@skills IS NOT NULL and LEN(@skills) > 0)
BEGIN
	insert into @tblFilterSkillIds SELECT Item FROM UTIL_SplitString(@skills,',');
END

--Status
DECLARE @tblFilterStatus table(Status int);
IF (@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	insert into @tblFilterStatus SELECT Item FROM UTIL_SplitString(@status,',');
END

--Enrolled Periods
DECLARE @tblFilterEnrollPeriods table(EnrollPeriods int);
IF (@enrolledPeriods IS NOT NULL and LEN(@enrolledPeriods) > 0)
BEGIN
	insert into @tblFilterEnrollPeriods SELECT Item FROM UTIL_SplitString(@enrolledPeriods,',');
END

--Due Periods
DECLARE @tblFilterDuePeriods table(DuePeriods int);
IF (@duePeriods IS NOT NULL and LEN(@duePeriods) > 0)
BEGIN
	insert into @tblFilterDuePeriods SELECT Item FROM UTIL_SplitString(@duePeriods,',');
END

DECLARE @tblEnrolledModuleIds table(moduleId int);
DECLARE @tblDueModuleIds table(moduleId int);
DECLARE @tblModuleProviderFilterIds table(moduleId int);

--Deleting Filtered values from #allModulesToFilter
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);
IF(@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
	BEGIN
		INSERT INTO @tblModuleProviderFilterIds Select moduleId from #allModulesToFilter AS am inner join Modules as m on am.moduleId=m.Module_ID
														inner join MOOC_Course_Catalog AS mcc on mcc.MOOC_Course_ID=m.Module_LessonId
														inner join MOOC_Partners as mp on mp.Partner_ID=mcc.Partner_ID
														AND mcc.Partner_ID IN (Select Module_Provider from @tblFilterModuleProviders)
		INSERT INTO @tblModuleProviderFilterIds 
		SELECT Module_ID FROM Modules 
		WHERE  Module_ID IN (SELECT moduleId FROM #allModulesToFilter)
		AND    Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0
		AND    JSON_VALUE(Module_Metadata, '$.moduleCourseType') IN (SELECT Module_Provider FROM @tblFilterModuleProviders);
		DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblModuleProviderFilterIds);
	END

IF(@skills IS NOT NULL and LEN(@skills) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from #allModulesToFilter as m inner join Modules as mod on mod.Module_ID=m.moduleId 
														inner join Skills as s on mod.Skill_ID=s.Skill_ID
														AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	
IF(@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	IF(LEN(@status)=1)
	BEGIN
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=1)) --In Progress
			BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
																AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0));
			END
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=0)) --Not Started
		BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
															AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0));
		END
	END	
END

IF(@enrolledPeriods IS NOT NULL AND LEN(@enrolledPeriods)>0)
BEGIN
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=1)) --YESTERDAY
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=2)) --Today
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=4)) --LAST 7 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=5)) --LAST 30 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=6)) --LAST 90 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=7)) --LAST 180 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=8)) --LAST 365 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=9)) --Greater than 365 Days ago
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblEnrolledModuleIds);
END

IF(@duePeriods IS NOT NULL AND LEN(@duePeriods)>0)
BEGIN
	IF(@excludePastDueModules = 0 AND EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=2)) --Today
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=3)) --Tomorrow
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=10)) --Next 7 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND  DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=11)) --Next 30 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=12)) --Next 90 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=13)) --Next 180 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=14)) --Next 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=15)) --Greater than 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;

	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblDueModuleIds);
END

SET @filteredModulesCount = (Select Count(moduleId) from #allModulesToFilter); 
--
IF @sortColumn = 0  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules   
  union  
  Select * from #tblLiveModules 
  union  
  Select * from #tblILTModules  Order By dueDate,modulePriority ASC
  
INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn ASC ;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
END  
ELSE
BEGIN
	INSERT INTO  
	 #tblAccessibleModules  	
	  Select * from #tblSPModules
	  union  
	  Select * from #tblLiveModules  
	  union  
	  Select * from #tblILTModules  
	  union  
	  Select * from #tblMoocModules 

	--Filtering out results based on filter
	DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);
	-- Sort by Due Date  
	IF @sortColumn = 1  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	END  
END

select   
moduleId,  
moduleType,  
modulePriority,  
dueDate,  
lastAccessedOn,  
enrolledOn,  
(  
 select TOP 1  
 Module_ID as moduleId,  
 Enrollment_Type as enrollmentType,  
 Audience_Metadata as audienceMeta,  
 Participation_Log as participationLog,  
 Completion_Percentage as completionPercentage,  
 Is_Complete as isCompleted,  
 Completion_Due_Date as completionDueDate,  
 Published_On as publishedDate,  
 Updated_On as updatedOn  
 from Module_Audiences where Module_Id = moduleId and User_Id = @userId  
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleAudienceJSON,  
(  
 select TOP 1  
 Module_Type as moduleType,  
 Module_LessonId as lessonId,  
 Module_ID as moduleId,  
 Module_Name as name,  
 Module_Activity_Count as activityCount,  
 Module_Metadata as metaInformation,  
 Module_Due_Date as moduleDueDate,  
 Module_State as state,  
 Skill_ID as skillId,  
 Module_Description as description,  
 Module_Auto_Publish as autoPublish,  
 Allow_Self_Enrollment as allowSelfEnrollment,
 Module_Image_URL as imageUrl  
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 mpq.Prerequesite_Module_Id as PrerequesiteModuleId,  
 mpq.Module_Id as ModuleId,
 m.Module_Name as name,
 ma.Is_Complete as isComplete
 from Module_Prerequisites mpq
 JOIN Modules m on mpq.Prerequesite_Module_Id = m.Module_ID
 LEFT JOIN Module_Audiences ma on mpq.Prerequesite_Module_Id = ma.Module_ID and ma.User_Id = @userId
 where mpq.Module_Id = moduleId
 FOR JSON PATH  
) as modulePrerequisitesJSON,  
(  
 select  
 Module_Activities_Mapping.Activity_ID as activityId,  
 cast  
 (  
 case   
 when exists (select 1 from Learner_Activity_Completion where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = @userId and Is_Complete = 1) then 1  
 else 0  
 end  
 as bit) as isConsumed,  
 Activity_Type_ID as activityType  
 from Module_Activities_Mapping inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID  
 where Module_Id = moduleId   
 FOR JSON PATH  
) as activitiesJSON,  
(  
 select TOP 1  
 Program_Id as programId,  
 Skill_Name as name  
 from Modules inner join Skills on Modules.Skill_Id = Skills.Skill_Id  
 where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleSkillJSON  
from #tblFinalResult ORDER BY Id  

SELECT * FROM #applicableFilters;
END    
GO
---- End of Script 11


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
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent, Attempt_Number )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status,Updated_On, @now, Timespent, Attempt_Number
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
---- End of Script 12


IF (SELECT JSON_VALUE(Setting_Value,'$.clientDefaults.toEnableProctoring') FROM Application_Settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding toEnableProctoring property to clientDefaultsunder Setting_Id = 42';
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.clientDefaults.toEnableProctoring', CAST(0 AS BIT))
	WHERE Setting_Id = 42
END
ELSE
	PRINT 'toEnableProctoring property is already in clientDefaults exists under Setting_Id = 42';
GO
---- End of Script 13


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
	@includeStartAndEndDateForJourney bit = 0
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
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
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

				+ @moduleAudienceFilter 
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
	CAST(SWITCHOFFSET(MIN(ma.published_on),ISNULL(@timezoneOffsetInMins,330)) AS DATETIME)  as startDate,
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

GO
---- End of Script 14


CREATE OR ALTER          PROCEDURE [dbo].[GetLearnerModuleAnalytics]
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
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @ModuleAttributes AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasModuleTypeId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleTypeId','[' + @moduleTerminology + ' Type Id]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

CREATE TABLE #tblModuleAttributes
(
  Module_Id INT
)

IF @isReport = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX)
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B

DECLARE @TableColumns NVARCHAR(MAX);

SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> ''
	BEGIN
		SET @Query = 'INSERT INTO #tblModuleAttributes 
					SELECT  *
				 FROM 
				 (SELECT Module_Attribute_Values.Module_Id,
				 Module_Attribute_Definitions.Attribute_Name,
				 Module_Attribute_Values.Attribute_Value
				  FROM Module_Attribute_Definitions
				  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
				 ) as PivotData
				 PIVOT
				 (
					MIN(Attribute_Value)
					FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
				 ) AS PivotResult'
		EXEC(@Query)
	END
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

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Modules.Module_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Modules ON Journey_Modules.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
END 
ELSE IF @journeyId IS NOT NULL
BEGIN
	insert into #tblModuleJourneyNames
	SELECT 
	Journey_Modules.Module_Id,
	Journey_Name,
	JOURNEY_USERS.User_Id
	from Learner_Journeys
	INNER JOIN Journey_Modules ON Journey_Modules.Journey_Id =  Learner_Journeys.Journey_Id
	INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
	INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
	where Learner_Journeys.Journey_Id = @journeyId
END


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

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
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


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Module_Id,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1
	) as [Primary_Tag],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0
	) as [Secondary_Tag]
	from Modules
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END



SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0,'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ','
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,'Journey_Name as ' + @aliasJourneyName+',','') +
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ',' + 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ',','') 
 + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+IIF(@journeyId IS NULL,'(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1, 'Completion_Percentage as ' + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Module_AccessDetails_View.Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Module_AccessDetails_View.Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Latest_Activity_On,Completed_On) else Latest_Activity_On end as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',CostPerLearner as '+ @aliasCostPerLearner +',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@isReport = 1 AND @ModuleAttributeColumns <> '', ',' + @ModuleAttributeColumns,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
' + IIF(@ManagerColumnUserName is not null, ',' + @ManagerColumnUserName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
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

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	JSON_VALUE(Batch_MetaData,''$.costperlearner'') as CostPerLearner,
	Batch_End_Date,
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END


SET @Query = N'
insert into #tblFilteredModuleAndUserIdsWithDuplicates
select User_Id,Module_Id,TotalCount
from
(
	SELECT  
	Users.User_Id,
	Modules.Module_Id,
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
	' + (select TOP 1 Item from UTIL_SplitString(@SelectColumns,',') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join Module_Audiences on Module_Audiences.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = Module_Audiences.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
	(
		select
		COUNT
		(
			DISTINCT
			(
				case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
			)
		) as AssesmentCount,
		COUNT
		(
			DISTINCT
			(
				case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
			)
		) as PassCount,
		AVG(UserScorePercentage) as AverageScore
		' 
		+
			case when @fetchAssesmentResult = 1 then
			',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
				MAX(Result)
			else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			end'
			else
			',null'
			end
		 + ' as AssesmentResult
		from
		Module_Activities_Mapping 
		INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
		LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
		where Module_Id = Modules.Module_Id
		group by Module_Id
	) activityDetail '
	else
	' '
	end
	
	+
	@iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery
	+
	@moduleAudienceFilter
	+
	' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
)a
'

EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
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
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Module_AccessDetails_View.Started_On','CAST(SWITCHOFFSET(Module_AccessDetails_View.Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
ELSE 
'INNER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end






set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)



END

GO
---- End of Script 15


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ========================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent detailed analytics 
-- ========================================================
CREATE OR ALTER   PROCEDURE [dbo].[GetLearnerTimeSpentDetailedAnalytics]
(
   @udfFilterJson NVARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userStatus INT,
	@moduleType INT,
	@activityType INT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@searchText NVARCHAR(150),
	@timezoneOffsetInMins INT,
	@provider INT,
	@isReport BIT,
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @udfSummaryColumnName nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max) = '';
	declare @userDetailsColumns nvarchar(max) = '';
	declare @dummySelectQuery nvarchar(max) = '';
	declare @managerColumnName AS nvarchar(max);
	declare @managerColumnUserName AS nvarchar(max);
	declare @managerTableColumns AS nvarchar(max);

	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  
	declare @batchTerminology VARCHAR(300) = 'Batch'  

	declare @activityTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Type]', 'activityType')
	declare @activityNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Name]', 'activityName')
	declare @providerHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Provider]', 'provider')
	declare @moduleTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')
	declare @moduleNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')
	declare @activityStatusHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Status]', 'activityStatus')
	declare @durationHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Duration (mins)]', 'duration')
	declare @enrolledOnHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Enrolled On]', 'enrolledOn')
	declare @completedOnHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Completed On]', 'completedOn')
	declare @languageHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Language]', 'language')
	SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

	SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

	-- default order by field
	SET  @orderBy = ISNULL(@orderBy,'userName') 

	-- Sub Admin Filter
	set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
    (select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ') 
            from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
                from Admin_User_Data_Access_Restrictions 
				where Admin_user_id = @adminUserId
				group by admin_user_id, field_id
            ) as tmp)
    , '');

	-- udf filter
	IF @udfFilterJson is not null
	begin
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
		(
			select
				string_agg(
					case when fieldValue is null  
					then  
						'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' is null '  
					else  
						'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')'   
					end,
					' and '
				)
			from OPENJSON(@udfFilterJson)  
			WITH   
			(     
				fieldId   NVARCHAR(20)   '$.fieldId',    
				fieldValue  NVARCHAR(300)  '$.fieldValue'  
			)as udfFilter 
		)
		, '')
	end

	-- first name filter
	if ISNULL(@firstName, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''
		
	-- last name filter
	if ISNULL(@lastName, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''
		
	-- user name filter
	if ISNULL(@userName, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''

	-- email filter
	if ISNULL(@email, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''
		
	-- user status filter
	if ISNULL(@userStatus, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))

	if ISNULL(@searchText, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
		(
			Users.First_Name like ''%' + @searchText + '%''
			or Users.Last_Name like ''%' + @searchText + '%''
			or Users.User_Name like ''%' + @searchText + '%''
			or Users.Email like ''%' + @searchText + '%''
		)
		'
	-- fetching manager info when @isReport = 1 and is only enabled for report's export functionality

	if @isReport = 1
	BEGIN
	SELECT @managerColumnName = ISNULL(@managerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @managerColumnUserName= ISNULL(@managerColumnUserName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @managerTableColumns= ISNULL(@managerTableColumns + ',','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds

		drop table if exists #tblUserManagerMapping

		Create TABLE #tblUserManagerMapping
		(
			User_Id INT
		)

		SET @Query = 'ALTER TABLE #tblUserManagerMapping ADD ' + @managerTableColumns
	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerMapping
		Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from Users
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @managerColumnName + ')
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
			from Users
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @managerColumnUserName + ')
		) as PivotTable) as p2
		ON p1.User_Id = p2.User_Id
	'
	EXEC(@Query)
	END

	set @userDetailsColumns = N'
		Users.User_Name ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		Users.First_Name + '' '' + Users.Last_Name ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		Users.Email ' + iif(@isReport = 1, '[Email]', 'email') + ',
		case
			when Users.User_Status = 1 then
				''Active''
			when Users.User_Status = 2 then
				''Inactive''
			when Users.User_Status = 3 then
				''Locked''
			when Users.User_Status = 4 then
				''Guest''
			else ''Unknown''
		end as ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
	'

	set @dummySelectQuery = N' 
		select top 0 
			' + @userDetailsColumns + '
			' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
			' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
			null ' + @languageHeaderAlias + ',
			null ' + @moduleNameHeaderAlias + ',
			null ' + @moduleTypeHeaderAlias + ',
			null ' + @providerHeaderAlias +',
			null ' + @activityTypeHeaderAlias + ',
			null ' + @activityNameHeaderAlias + ',
			null ' + @activityStatusHeaderAlias + ',
			null ' + @durationHeaderAlias + ',
			null timeSpent,
			null ' + @enrolledOnHeaderAlias + ',
			null ' + @completedOnHeaderAlias + '
			' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
		from Users
		LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
		' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
	'

	
	if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1 and isnull(@provider, 60000) between 60000 and 69999
	begin
		set @artifactQuery = N'
			select 
				' + @userDetailsColumns + '
				' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
				' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.provider ' + @providerHeaderAlias +',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleStatus ' + @activityStatusHeaderAlias + ',
				tmp.duration ' + @durationHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1 and tmp.timeSpent > 0, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + ',
				cast( SWITCHOFFSET(tmp.enrolledOn,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias + ',
				cast( SWITCHOFFSET(tmp.completedOn,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					concat(Constants_Artifact_Providers.Provider_Name, '' - '', Constants_Artifact_Providers.Provider_Type)  provider,
					null activityType,
					null activityName,
					''' + @artifactTerminology + ''' moduleType,
					Artifacts.Artifact_Name moduleName,
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent,
					Learner_Artifact_Analytics.User_Id,
					case when Artifact_Audiences.Is_Complete = 1
					then ''Completed''
					else ''In Progress''
					end as moduleStatus,
					CAST(Artifacts.Estimated_Duration_Seconds/60.0 as decimal(18,2)) as duration,
					Artifact_Audiences.Enrolled_On enrolledOn,
					Artifact_Audiences.Completed_On completedOn
				from Learner_Artifact_Analytics
				INNER JOIN Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				INNER JOIN Artifact_Audiences on Artifact_Audiences.User_Id = Learner_Artifact_Analytics.User_Id and Artifact_Audiences.Artifact_Id = Learner_Artifact_Analytics.Artifact_Id
				INNER JOIN Constants_Artifact_Providers 
					on Artifacts.Artifact_Provider = Constants_Artifact_Providers.Provider_Code
					and Artifacts.Artifact_Provider_Type = Constants_Artifact_Providers.Provider_Type
				where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				' + iif(@provider is not null, ' and Constants_Artifact_Providers.Provider_Id = ' + cast(@provider as varchar(100)), '') + '
				group by 
					Artifacts.Artifact_Id, 
					Artifacts.Artifact_Name, 
					Learner_Artifact_Analytics.User_Id, 
					Artifacts.Estimated_Duration_Seconds,
					Artifact_Audiences.Is_Complete,
					Artifact_Audiences.Enrolled_On,
					Artifact_Audiences.Completed_On,
					Constants_Artifact_Providers.Provider_Type,
					Constants_Artifact_Providers.Provider_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @artifactQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100 and @provider is null
	begin
		set @iltPrePostQuery = N'
			select 
				' + @userDetailsColumns + '
				' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
				' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				null ' + @providerHeaderAlias +',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.activityStatus ' + @activityStatusHeaderAlias + ',
				tmp.duration ' + @durationHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1 and tmp.timeSpent > 0, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + ',
				cast( SWITCHOFFSET(tmp.enrolledOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias + ',
				cast( SWITCHOFFSET(tmp.completedOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select  
					isnull(Constants_Language.Language_Name, ''English'') language,
					Constants_Activity_Types.Type_Name activityType,
					Activities.Activity_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						(2 * MAX(Activities.Estimated_Duration))
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id,
					case when Learner_Activity_Completion.Is_Complete = 1 
					then ''Completed''
					else ''In Progress''
					end as activityStatus,
					CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as duration,
					Activity_Audiences.start_time enrolledOn,
					Learner_Activity_Completion.Completed_On completedOn
				from Learner_Activity_Analytics
				left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id
				inner join (
					select min(start_time) start_time, activity_id, user_id 
					from Learner_Activity_Analytics
					group by activity_id, user_id 
				) Activity_Audiences on Activity_Audiences.Activity_Id = Learner_Activity_Analytics.Activity_Id and Activity_Audiences.User_Id = Learner_Activity_Analytics.User_Id
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Module_Audiences on Module_Audiences.Module_Id = Modules.Module_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				left join Constants_Language on Constants_Language.Disprz_Language_Code = iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null)
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(10)), '') + '
				group by Activities.Activity_Id, 
						 Constants_Activity_Types.Type_Name, 
						 Activities.Estimated_Duration,
						 Activities.Activity_Name, 
						 Modules.Module_Name, 
						 Learner_Activity_Analytics.User_Id,
						 Constants_Language.Language_Name,
						 Activity_Audiences.start_time,
						 Learner_Activity_Completion.Completed_On,
						 Learner_Activity_Completion.Is_Complete
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltPrePostQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101 and @provider is null
	begin
		set @iltQuery = N'
			select 
				' + @userDetailsColumns + '
				' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
				' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				null ' + @providerHeaderAlias +',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleStatus ' + @activityStatusHeaderAlias + ',
				tmp.duration ' + @durationHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1 and tmp.timeSpent > 0, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + ',
				cast( SWITCHOFFSET(tmp.enrolledOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias + ',
				cast( SWITCHOFFSET(tmp.completedOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					''' + @batchTerminology + ''' activityType,
					Module_Batches.Batch_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent,
					Module_Audiences.User_Id,
					case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)
					then ''Completed''
					when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)
					then ''In Progress''
					else
					''Not Started''
					end as moduleStatus,
					CAST(Modules.Module_Est_Time/60.0 as decimal(18,2)) as duration,
					Module_Audiences.Published_On enrolledOn,
					Module_Audiences.Completed_On completedOn
				FROM Module_Audiences
				INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
				INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
					AND Module_Batches.Batch_Id = JSON_VALUE(Audience_Metadata, ''$.batchId'')
				WHERE Modules.Module_Type = 4
				AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
				and Module_Audiences.Is_Complete = 1
				and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by 
					Modules.Module_Id, 
					Modules.Module_Name, 
					Module_Audiences.User_Id, 
					Module_Batches.Batch_Name,
					Modules.Module_Est_Time,
					Module_Audiences.Is_Complete,
					Module_Audiences.Completion_Percentage,
					Module_Audiences.Published_On,
					Module_Audiences.Completed_On
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltQuery = @dummySelectQuery

	if isnull(@moduleType, 1) = 1
	begin
		set @spQuery = N'
			select 
				' + @userDetailsColumns + '
				' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
				' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.provider ' + @providerHeaderAlias +',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.activityStatus ' + @activityStatusHeaderAlias + ',
				tmp.duration ' + @durationHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1 and tmp.timeSpent > 0, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + ',
				cast( SWITCHOFFSET(tmp.enrolledOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias + ',
				cast( SWITCHOFFSET(tmp.completedOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					case 
						when Document_Activity_Details.Activity_Id is not null then
							''Go1 Activity''
						else Constants_Activity_Types.Type_Name 
						end as activityType,
					Activities.Activity_Name activityName,
					''' + @spTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					MOOC_PARTNERS.Partner_Name provider,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id,
					case when Learner_Activity_Completion.Is_Complete = 1 
					then ''Completed''
					else ''In Progress''
					end as activityStatus,
					CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as duration,
					Activity_Audiences.start_time enrolledOn,
					Learner_Activity_Completion.Completed_On completedOn
				from Learner_Activity_Analytics
				left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id
				inner join (
					select min(start_time) start_time, activity_id, user_id 
					from Learner_Activity_Analytics
					group by activity_id, user_id 
				) Activity_Audiences on Activity_Audiences.Activity_Id = Learner_Activity_Analytics.Activity_Id and Activity_Audiences.User_Id = Learner_Activity_Analytics.User_Id
				inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Module_Audiences on Module_Audiences.User_Id = Learner_Activity_Analytics.User_Id and Module_Audiences.Module_Id = Modules.Module_Id
				left join Constants_Language 
					on Constants_Language.Disprz_Language_Code in (
						iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),
						iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
					)
				left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
					and Document_Activity_Details.file_extn=''zip''
					and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
				left join MOOC_PARTNERS on IIF(Modules.Module_Metadata = '''',0,cast(JSON_VALUE(Modules.Module_Metadata,''$.moduleCourseType'') as int)) = Partner_Id
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type=1 -- SP
				' + iif(
						@activityType is not null, 
						iif(
							@activityType = 100, 
							' and Document_Activity_Details.Activity_Id is not null '
							, ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50))) 
					, '') + '
				' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '
				group by Activities.Activity_ID, 
					Activities.Activity_Name, 
					Activities.Estimated_Duration,
					Modules.Module_Name, 
					Learner_Activity_Analytics.User_Id, 
					Document_Activity_Details.Activity_Id,
					Constants_Activity_Types.Type_Name,
					Constants_Language.Language_Name,
					MOOC_PARTNERS.Partner_Name,
					Learner_Activity_Completion.Is_Complete,
					Activity_Audiences.start_time,
					Learner_Activity_Completion.Completed_On
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end 
	else set @spQuery = @dummySelectQuery
	
	if isnull(@moduleType, 3) = 3 and @activityType is null
	begin
		set @moocQuery = N'
			select 
				' + @userDetailsColumns + '
				' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
				' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.provider ' + @providerHeaderAlias +',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleStatus ' + @activityStatusHeaderAlias + ',
				tmp.duration ' + @durationHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1 and tmp.timeSpent > 0, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + ',
				cast( SWITCHOFFSET(tmp.enrolledOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias + ',
				cast( SWITCHOFFSET(tmp.completedOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					null activityType,
					null activityName,
					''' + @moocTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					MOOC_PARTNERS.Partner_Name provider,
					cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as timeSpent,
					Module_Audiences.User_Id,
					case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)
					then ''Completed''
					when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)
					then ''In Progress''
					else
					''Not Started''
					end as moduleStatus,
					CAST(Modules.Module_Est_Time/60.0 as decimal(18,2))  as duration,
					Module_Audiences.Published_On enrolledOn,
					Module_Audiences.Completed_On completedOn
				from Module_Audiences
				inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
				inner join MOOC_Course_Catalog on MOOC_Course_Catalog.MOOC_Course_ID = Modules.Module_LessonId
				inner join MOOC_PARTNERS on MOOC_PARTNERS.Partner_Id = MOOC_Course_Catalog.Partner_Id
				left join Constants_Language
					on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
				where Modules.Module_Type=3 -- MOOC
				and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @moocQuery = @dummySelectQuery

	set @query = N'
		select 
			' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount,', '') + '
			*
		from (
			( ' + @artifactQuery + ' ) union all
			( ' + @iltPrePostQuery + ' ) union all
			( ' + @iltQuery + ' ) union all
			( ' + @spQuery + ' ) union all
			( ' + @moocQuery + ' )
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';
	exec(@query)
	
END
GO


---- End of Script 16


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

---- End of Script 17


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

---- End of Script 18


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
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent, Attempt_Number )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status,Updated_On, @now, Timespent, Attempt_Number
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
---- End of Script 19


/****** Object:  StoredProcedure [dbo].[GetModuleAnalyticsReport]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetModuleAnalyticsReport]
GO
/****** Object:  StoredProcedure [dbo].[GetModuleAnalyticsReport]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

--DIS-3538 Modified Procedure to consider timezoneoffset for valid and issued on
--END


--DIS--3323 Audience Analytics adding User Status Column and ability to Filter by this field
--START

CREATE   PROCEDURE [dbo].[GetModuleAnalyticsReport]
(
    -- Add the parameters for the stored procedure here
    @moduleId int,
	@details bit,
	@adminUserId INT = -1,

	--pagination Parameters
	@limit INT = 50,
	@offset INT = 0,

	--Sorting Parameters
	@sortBy NVARCHAR(200) = 'username',
	@sortDirection NVARCHAR(10) = 'ASC',

	--User Filter Parameters
	@firstname NVARCHAR(200) = null,
	@lastname NVARCHAR(200) = null,
	@userId NVARCHAR(200) = null,
	@email NVARCHAR(200) = null,
	@searchString NVARCHAR(MAX) = null,
	@udfFilters NVARCHAR(MAX) = null,

	--Status filter
	@status INT = -1,
	@userStatus INT = 0
)
AS
BEGIN

	--Local variable
	DECLARE @Query AS NVARCHAR(MAX)
	DECLARE @TableCreateColumns AS NVARCHAR(MAX)
	DECLARE @ColumnName AS NVARCHAR(MAX)
	DECLARE @whereQuery NVARCHAR(MAX)
	DECLARE @udfFilterQuery NVARCHAR(MAX)
	DECLARE @countQuery NVARCHAR(MAX)
	DECLARE @allowedUserIdsForAdminAccessCount INT 

	CREATE TABLE #tblTotalCount
	(
		TotalCount INT,
		CompletedCount INT,
		InProgressCount INT,
		NotStartedCount INT
	)

	CREATE TABLE #tblUserIds
	(
		UserId INT
	)

    -- Insert statements for procedure here
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Module_Audiences WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))

	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		INSERT INTO #tblUserIds
		SELECT User_Id 
		FROM Module_Audiences
		WHERE Module_Id = @moduleId
	END


	SELECT @ColumnName= ISNULL(@ColumnName + ',','') + QUOTENAME(Field_ID)
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames ORDER BY Field_Id

	SELECT @TableCreateColumns = ISNULL(@TableCreateColumns + ',','')  + QUOTENAME(Field_ID) + ' NVARCHAR(500) '
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames ORDER BY Field_Id
    
	CREATE TABLE #tblUserUDFs
	(
		[userfullname] NVARCHAR(500),
		[username] NVARCHAR(200),
		[userid] int,
		[userstatus] int
	)

	SET @Query = 'ALTER TABLE #tblUserUDFs ADD ' + @TableCreateColumns
	EXEC(@Query)

	SET @Query = N'
		INSERT INTO #tblUserUDFs
		SELECT * FROM 
		(
			SELECT (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [userfullname],
					u.User_Name as [username],
					u.User_Id as [userid],
					u.User_Status as [userstatus],
					omdd.Field_Id as fieldId,
					case when lower(Field_Type) = ''string'' then umd.Field_Value else List_Item_Value end as fieldValue
			FROM Users u
			left join User_Meta_Data umd on u.User_Id = umd.User_Id
			left join Organisation_Meta_Data_Definitions omdd on umd.Field_Id = omdd.Field_Id
			left join User_Defined_Fields_List_Master 
				on umd.Field_Id = User_Defined_Fields_List_Master.Field_Id 
				and umd.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(500))
			WHERE u.User_Id in (SELECT UserId from #tblUserIds)
		) as UserDetails
		PIVOT 
		(
		MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
		) as PivotTable
	'
	EXEC(@Query)

	DECLARE @ModuleAttributeColumns as NVARCHAR(MAX)
	SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions as mad 
		 join Module_Attribute_Values as mav 
		 on mad.Attribute_Id = mav.Attribute_Id
		 where mav.Module_Id = @moduleId
        ) AS B

	CREATE TABLE #tblModuleAttributes
	(
		Module_Id INT
	);

	DECLARE @TableAttributeColumns NVARCHAR(MAX);

	SELECT @TableAttributeColumns= ISNULL(@TableAttributeColumns + ',','') 
       + columnName
		FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' NVARCHAR(300)' AS columnName FROM Module_Attribute_Definitions AS mad 
		JOIN Module_Attribute_Values AS mav ON mad.Attribute_Id = mav.Attribute_Id
		WHERE mav.Module_Id = @moduleId) AS columnNames

	SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableAttributeColumns
	EXEC(@query)
	IF @ModuleAttributeColumns <> ''
		BEGIN
			SET @Query = 'INSERT INTO #tblModuleAttributes
					SELECT  *
					 FROM 
					 (SELECT Module_Attribute_Values.Module_Id,
					 Module_Attribute_Definitions.Attribute_Name,
					 Module_Attribute_Values.Attribute_Value
					  FROM Module_Attribute_Definitions
					  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
					  where Module_Attribute_Values.Module_Id = ' + cast(@moduleId as varchar(10)) + ' 
					 ) as PivotData
					 PIVOT
					 (
						MIN(Attribute_Value)
						FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
					 ) AS PivotResult'
		EXEC(@Query)
	END


	SET @whereQuery = ' '
	SET @udfFilterQuery = ' '

	SET @searchString = RTRIM(LTRIM(ISNULL(@searchString, '')))
	SET @firstname = RTRIM(LTRIM(ISNULL(@firstname, '')))
	SET @lastname = RTRIM(LTRIM(ISNULL(@lastname, '')))
	SET @userId = RTRIM(LTRIM(ISNULL(@userId, ''))) 
	SET @email = RTRIM(LTRIM(ISNULL(@email, '')))

	if @searchString = ''
	BEGIN
		if @firstname <> '' 
			SET @whereQuery += ' and first_name like ''%' + @firstname + '%'' '

		if @lastname <> '' 
			SET @whereQuery += ' and last_name like ''%' + @lastname + '%'' '

		if @userId <> '' 
			SET @whereQuery += ' and user_name like ''%' + @userId + '%'' '

		if  @email <> '' 
			SET @whereQuery += ' and email like ''%' + @email + '%'' '
	END

	ELSE
		SET @whereQuery += ' and ( first_name like ''%' + @searchString + '%'' 
			or last_name like ''%' + @searchString + '%'' 
			or user_name like ''%' + @searchString + '%'' 
			or email like ''%' + @searchString + '%'' ) '

	if @userStatus <> 0
		SET @whereQuery += ' and user_status = ' + cast(@userStatus as varchar(10)) + ' '

	SET @Query = 
	N'
	select * from
	(
		select *,
			case 
				when (iscomplete = 1 and completedon is not null) then 
					''Completed''
				when (iscomplete = 0 and (completionpercentage > 0 or (moduletype = 1 and startedon is not null))) then 
					''In Progress''
				else
					''Not Started''
			end as [status]
		from 
		(
			select 
				#tblUserUDFs.*,
				Published_On as [enrolledon],
				Enrollment_Type as [enrollmenttype], 
				Completion_Due_Date as [moduleduedate],
				case when Modules.Module_Type = 1 then
				(
					select MIN(Start_Time) from Learner_Activity_Analytics
					INNER JOIN Module_Activities_Mapping ON Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
					WHERE Module_Activities_Mapping.Module_Id = Modules.Module_Id
					AND Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id 
				)
				else
					null
				end as [startedon],
				Completed_On as [completedon],
				Completion_Percentage [completionpercentage],
				Is_Complete as [iscomplete],
				Modules.Module_Type as [moduletype]'
				+ IIF(@ModuleAttributeColumns <> '', ',' + @ModuleAttributeColumns,'') + '
			from Module_Audiences
			inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
			inner join Users on Module_Audiences.User_Id = Users.User_Id
			inner join #tblUserUDFs on #tblUserUDFs.UserId = Users.User_Id
			LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id
			where Module_Audiences.Module_Id = ' + cast(@moduleId as varchar(10)) + '
			' + @whereQuery + '
		) as subquery
	) as sourcetable WHERE 1=1 
	'


	if @udfFilters is not null and ISJSON(@udfFilters) = 1
	BEGIN
		SET @udfFilterQuery = (
			select string_agg(whereclause, ' and ')
			from (
				select
					concat( '[', Field_Id, '] in ( ', 
						string_agg(
							'''' + list_item_value + '''', ','
						) 
					, ') ') whereclause,
					1 dummyColumn
				from (

					select List_Item_Value, Field_Id
					from openjson( @udfFilters)
						with (
							fieldId int,
							fieldType nvarchar(50),
							stringVal nvarchar(200),
							listVal nvarchar(max)
						) as udfFilter
					inner join User_Defined_Fields_List_Master on User_Defined_Fields_List_Master.Field_Id = Field_Id
					where list_item_id in ( (select * from STRING_SPLIT(listVal, ',')))
					and fieldType = 'List'
				) as filters
				group by Field_Id
				union
				select concat('[', fieldId, '] like ''%' + stringVal + '%''') whereclause,
					1 dummyColumn
				from openjson( @udfFilters)
					with (
						fieldId int,
						fieldType nvarchar(50),
						stringVal nvarchar(200),
						listVal nvarchar(max)
					) as udfFilter
				where fieldType = 'String'
			) listFilters group by dummyColumn
		)
		if LTRIM(rtrim(@udfFilterQuery)) <> ''
			SET @Query =  @Query + ' and ' + @udfFilterQuery + ' '
	END

	SET @countQuery = N'
		select 
			count(1) TotalCount,
			sum(
				case 
				when status = ''Completed'' then
					1
				else 0
				end
			) CompletedCount,
			sum(
				case 
				when status = ''In Progress'' then
					1
				else 0
				end
			) InProgressCount,
			sum(
				case 
				when status = ''Not Started'' then
					1
				else 0
				end
			) NotStartedCount
		from (' + @Query + ') as allAudience 
	'
	insert into #tblTotalCount EXEC(@countQuery)

	--if status filter is present 
	if @status <> -1
		if @status = 0
			SET @Query += ' and status = ''Not Started'''
		else if @status = 1
			SET @Query += ' and status = ''In Progress'''
		else if @status = 2
			SET @Query += ' and status = ''Completed'''

	if ISNULL(@sortBy, '') = ''
		SET @sortBy = 'username'
	SET @Query += N' order by [' + @sortBy + '] ' + ISNULL(@sortDirection, 'asc') + '
			offset ' + cast(@offset as varchar(50)) + ' rows'

	if @limit <> -1 
	begin
		SET @Query += ' fetch next ' + cast(@limit as varchar(50)) + ' rows only '
	end

	if @details = 0
		SET @Query = 'select userid from ( ' + @Query + ' ) as userList'

	EXEC(@Query)

	select 
		ISNULL(TotalCount, 0) TotalCount,
		ISNULL(CompletedCount, 0) CompletedCount,
		ISNULL(InProgressCount, 0) InProgressCount,
		ISNULL(NotStartedCount, 0) NotStartedCount
	from #tblTotalCount

	DROP TABLE #tblTotalCount
	DROP TABLE #tblUserUDFs
	DROP TABLE #tblUserIds
	DROP Table #tblModuleAttributes

END

GO
---- End of Script 20


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ========================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent detailed analytics 
-- ========================================================
CREATE OR ALTER   PROCEDURE [dbo].[GetLearnerTimeSpentDetailedAnalytics]
(
   @udfFilterJson NVARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userStatus INT,
	@moduleType INT,
	@activityType INT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@searchText NVARCHAR(150),
	@timezoneOffsetInMins INT,
	@provider INT,
	@isReport BIT,
	@includeTotalCount BIT
)
AS
BEGIN
	set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
	set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

	declare @udfSummaryColumnName nvarchar(max);
	declare @subAdminFilter nvarchar(max);
	declare @artifactQuery nvarchar(max);
	declare @iltQuery nvarchar(max);
	declare @iltPrePostQuery nvarchar(max);
	declare @spQuery nvarchar(max);
	declare @moocQuery nvarchar(max);
	declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max) = '';
	declare @userDetailsColumns nvarchar(max) = '';
	declare @dummySelectQuery nvarchar(max) = '';
	declare @managerColumnName AS nvarchar(max);
	declare @managerColumnUserName AS nvarchar(max);
	declare @managerTableColumns AS nvarchar(max);

	declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

	declare @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
	declare @artifactTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
	declare @spTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
	declare @iltTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')  
	declare @moocTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  
	declare @batchTerminology VARCHAR(300) = 'Batch'  

	declare @activityTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Type]', 'activityType')
	declare @activityNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Name]', 'activityName')
	declare @providerHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Provider]', 'provider')
	declare @moduleTypeHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')
	declare @moduleNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')
	declare @activityStatusHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Activity Status]', 'activityStatus')
	declare @durationHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Duration (mins)]', 'duration')
	declare @enrolledOnHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Enrolled On]', 'enrolledOn')
	declare @completedOnHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Completed On]', 'completedOn')
	declare @languageHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Language]', 'language')
	SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

	SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

	-- default order by field
	SET  @orderBy = ISNULL(@orderBy,'userName') 

	-- Sub Admin Filter
	set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
    (select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ') 
            from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
                from Admin_User_Data_Access_Restrictions 
				where Admin_user_id = @adminUserId
				group by admin_user_id, field_id
            ) as tmp)
    , '');

	-- udf filter
	IF @udfFilterJson is not null
	begin
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
		(
			select
				string_agg(
					case when fieldValue is null  
					then  
						'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' is null '  
					else  
						'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')'   
					end,
					' and '
				)
			from OPENJSON(@udfFilterJson)  
			WITH   
			(     
				fieldId   NVARCHAR(20)   '$.fieldId',    
				fieldValue  NVARCHAR(300)  '$.fieldValue'  
			)as udfFilter 
		)
		, '')
	end

	-- first name filter
	if ISNULL(@firstName, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''
		
	-- last name filter
	if ISNULL(@lastName, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''
		
	-- user name filter
	if ISNULL(@userName, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''

	-- email filter
	if ISNULL(@email, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''
		
	-- user status filter
	if ISNULL(@userStatus, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))

	if ISNULL(@searchText, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
		(
			Users.First_Name like ''%' + @searchText + '%''
			or Users.Last_Name like ''%' + @searchText + '%''
			or Users.User_Name like ''%' + @searchText + '%''
			or Users.Email like ''%' + @searchText + '%''
		)
		'
	-- fetching manager info when @isReport = 1 and is only enabled for report's export functionality

	if @isReport = 1
	BEGIN
	SELECT @managerColumnName = ISNULL(@managerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @managerColumnUserName= ISNULL(@managerColumnUserName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @managerTableColumns= ISNULL(@managerTableColumns + ',','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds

		drop table if exists #tblUserManagerMapping

		Create TABLE #tblUserManagerMapping
		(
			User_Id INT
		)

		SET @Query = 'ALTER TABLE #tblUserManagerMapping ADD ' + @managerTableColumns
	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerMapping
		Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from Users
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @managerColumnName + ')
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
			from Users
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @managerColumnUserName + ')
		) as PivotTable) as p2
		ON p1.User_Id = p2.User_Id
	'
	EXEC(@Query)
	END

	set @userDetailsColumns = N'
		Users.User_Name ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		Users.First_Name + '' '' + Users.Last_Name ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		Users.Email ' + iif(@isReport = 1, '[Email]', 'email') + ',
		case
			when Users.User_Status = 1 then
				''Active''
			when Users.User_Status = 2 then
				''Inactive''
			when Users.User_Status = 3 then
				''Locked''
			when Users.User_Status = 4 then
				''Guest''
			else ''Unknown''
		end as ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
	'

	set @dummySelectQuery = N' 
		select top 0 
			' + @userDetailsColumns + '
			' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
			' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
			null ' + @languageHeaderAlias + ',
			null ' + @moduleNameHeaderAlias + ',
			null ' + @moduleTypeHeaderAlias + ',
			null ' + @providerHeaderAlias +',
			null ' + @activityTypeHeaderAlias + ',
			null ' + @activityNameHeaderAlias + ',
			null ' + @activityStatusHeaderAlias + ',
			null ' + @durationHeaderAlias + ',
			null timeSpent,
			null ' + @enrolledOnHeaderAlias + ',
			null ' + @completedOnHeaderAlias + '
			' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
		from Users
		LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
		' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
	'

	
	if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1 and isnull(@provider, 60000) between 60000 and 69999
	begin
		set @artifactQuery = N'
			select 
				' + @userDetailsColumns + '
				' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
				' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.provider ' + @providerHeaderAlias +',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleStatus ' + @activityStatusHeaderAlias + ',
				tmp.duration ' + @durationHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1 and tmp.timeSpent > 0, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + ',
				cast( SWITCHOFFSET(tmp.enrolledOn,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias + ',
				cast( SWITCHOFFSET(tmp.completedOn,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					concat(Constants_Artifact_Providers.Provider_Name, '' - '', Constants_Artifact_Providers.Provider_Type)  provider,
					null activityType,
					null activityName,
					''' + @artifactTerminology + ''' moduleType,
					Artifacts.Artifact_Name moduleName,
					cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent,
					Learner_Artifact_Analytics.User_Id,
					case when Artifact_Audiences.Is_Complete = 1
					then ''Completed''
					else ''In Progress''
					end as moduleStatus,
					CAST(Artifacts.Estimated_Duration_Seconds/60.0 as decimal(18,2)) as duration,
					Artifact_Audiences.Enrolled_On enrolledOn,
					Artifact_Audiences.Completed_On completedOn
				from Learner_Artifact_Analytics
				INNER JOIN Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				INNER JOIN Artifact_Audiences on Artifact_Audiences.User_Id = Learner_Artifact_Analytics.User_Id and Artifact_Audiences.Artifact_Id = Learner_Artifact_Analytics.Artifact_Id
				INNER JOIN Constants_Artifact_Providers 
					on Artifacts.Artifact_Provider = Constants_Artifact_Providers.Provider_Code
					and Artifacts.Artifact_Provider_Type = Constants_Artifact_Providers.Provider_Type
				where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				' + iif(@provider is not null, ' and Constants_Artifact_Providers.Provider_Id = ' + cast(@provider as varchar(100)), '') + '
				group by 
					Artifacts.Artifact_Id, 
					Artifacts.Artifact_Name, 
					Learner_Artifact_Analytics.User_Id, 
					Artifacts.Estimated_Duration_Seconds,
					Artifact_Audiences.Is_Complete,
					Artifact_Audiences.Enrolled_On,
					Artifact_Audiences.Completed_On,
					Constants_Artifact_Providers.Provider_Type,
					Constants_Artifact_Providers.Provider_Name
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @artifactQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100 and @provider is null
	begin
		set @iltPrePostQuery = N'
			select 
				' + @userDetailsColumns + '
				' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
				' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				null ' + @providerHeaderAlias +',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.activityStatus ' + @activityStatusHeaderAlias + ',
				tmp.duration ' + @durationHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1 and tmp.timeSpent > 0, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + ',
				cast( SWITCHOFFSET(tmp.enrolledOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias + ',
				cast( SWITCHOFFSET(tmp.completedOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select  
					isnull(Constants_Language.Language_Name, ''English'') language,
					Constants_Activity_Types.Type_Name activityType,
					Activities.Activity_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						(2 * MAX(Activities.Estimated_Duration))
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id,
					case when Learner_Activity_Completion.Is_Complete = 1 
					then ''Completed''
					else ''In Progress''
					end as activityStatus,
					CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as duration,
					Activity_Audiences.start_time enrolledOn,
					Learner_Activity_Completion.Completed_On completedOn
				from Learner_Activity_Analytics
				left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id
				inner join (
					select min(start_time) start_time, activity_id, user_id 
					from Learner_Activity_Analytics
					group by activity_id, user_id 
				) Activity_Audiences on Activity_Audiences.Activity_Id = Learner_Activity_Analytics.Activity_Id and Activity_Audiences.User_Id = Learner_Activity_Analytics.User_Id
				inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Module_Audiences on Module_Audiences.Module_Id = Modules.Module_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_Id
				inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				left join Constants_Language on Constants_Language.Disprz_Language_Code = iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null)
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type = 4 -- ILT
				' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(10)), '') + '
				group by Activities.Activity_Id, 
						 Constants_Activity_Types.Type_Name, 
						 Activities.Estimated_Duration,
						 Activities.Activity_Name, 
						 Modules.Module_Name, 
						 Learner_Activity_Analytics.User_Id,
						 Constants_Language.Language_Name,
						 Activity_Audiences.start_time,
						 Learner_Activity_Completion.Completed_On,
						 Learner_Activity_Completion.Is_Complete
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltPrePostQuery = @dummySelectQuery

	if isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101 and @provider is null
	begin
		set @iltQuery = N'
			select 
				' + @userDetailsColumns + '
				' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
				' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
				''English'' ' + @languageHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				null ' + @providerHeaderAlias +',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleStatus ' + @activityStatusHeaderAlias + ',
				tmp.duration ' + @durationHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1 and tmp.timeSpent > 0, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + ',
				cast( SWITCHOFFSET(tmp.enrolledOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias + ',
				cast( SWITCHOFFSET(tmp.completedOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select 
					''' + @batchTerminology + ''' activityType,
					Module_Batches.Batch_Name activityName,
					''' + @iltTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent,
					Module_Audiences.User_Id,
					case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)
					then ''Completed''
					when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)
					then ''In Progress''
					else
					''Not Started''
					end as moduleStatus,
					CAST(Modules.Module_Est_Time/60.0 as decimal(18,2)) as duration,
					Module_Audiences.Published_On enrolledOn,
					Module_Audiences.Completed_On completedOn
				FROM Module_Audiences
				INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
				INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
					AND Module_Batches.Batch_Id = JSON_VALUE(Audience_Metadata, ''$.batchId'')
				WHERE Modules.Module_Type = 4
				AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
				and Module_Audiences.Is_Complete = 1
				and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				group by 
					Modules.Module_Id, 
					Modules.Module_Name, 
					Module_Audiences.User_Id, 
					Module_Batches.Batch_Name,
					Modules.Module_Est_Time,
					Module_Audiences.Is_Complete,
					Module_Audiences.Completion_Percentage,
					Module_Audiences.Published_On,
					Module_Audiences.Completed_On
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @iltQuery = @dummySelectQuery

	if isnull(@moduleType, 1) = 1
	begin
		set @spQuery = N'
			select 
				' + @userDetailsColumns + '
				' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
				' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.provider ' + @providerHeaderAlias +',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.activityStatus ' + @activityStatusHeaderAlias + ',
				tmp.duration ' + @durationHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1 and tmp.timeSpent > 0, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + ',
				cast( SWITCHOFFSET(tmp.enrolledOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias + ',
				cast( SWITCHOFFSET(tmp.completedOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					case 
						when Document_Activity_Details.Activity_Id is not null then
							''Go1 Activity''
						else Constants_Activity_Types.Type_Name 
						end as activityType,
					Activities.Activity_Name activityName,
					''' + @spTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					MOOC_PARTNERS.Partner_Name provider,
					cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						2 * MAX(Activities.Estimated_Duration)
					) / 60.0 as decimal(18,2)) timeSpent,
					Learner_Activity_Analytics.User_Id,
					case when Learner_Activity_Completion.Is_Complete = 1 
					then ''Completed''
					else ''In Progress''
					end as activityStatus,
					CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as duration,
					Activity_Audiences.start_time enrolledOn,
					Learner_Activity_Completion.Completed_On completedOn
				from Learner_Activity_Analytics
				left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id
				inner join (
					select min(start_time) start_time, activity_id, user_id 
					from Learner_Activity_Analytics
					group by activity_id, user_id 
				) Activity_Audiences on Activity_Audiences.Activity_Id = Learner_Activity_Analytics.Activity_Id and Activity_Audiences.User_Id = Learner_Activity_Analytics.User_Id
				inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
				inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id
				inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
				inner join Module_Audiences on Module_Audiences.User_Id = Learner_Activity_Analytics.User_Id and Module_Audiences.Module_Id = Modules.Module_Id
				left join Constants_Language 
					on Constants_Language.Disprz_Language_Code in (
						iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),
						iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
					)
				left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
					and Document_Activity_Details.file_extn=''zip''
					and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
				left join MOOC_PARTNERS on IIF(Modules.Module_Metadata = '''',0,cast(JSON_VALUE(Modules.Module_Metadata,''$.moduleCourseType'') as int)) = Partner_Id
				where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				and Modules.Module_Type=1 -- SP
				' + iif(
						@activityType is not null, 
						iif(
							@activityType = 100, 
							' and Document_Activity_Details.Activity_Id is not null '
							, ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50))) 
					, '') + '
				' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '
				group by Activities.Activity_ID, 
					Activities.Activity_Name, 
					Activities.Estimated_Duration,
					Modules.Module_Name, 
					Learner_Activity_Analytics.User_Id, 
					Document_Activity_Details.Activity_Id,
					Constants_Activity_Types.Type_Name,
					Constants_Language.Language_Name,
					MOOC_PARTNERS.Partner_Name,
					Learner_Activity_Completion.Is_Complete,
					Activity_Audiences.start_time,
					Learner_Activity_Completion.Completed_On
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end 
	else set @spQuery = @dummySelectQuery
	
	if isnull(@moduleType, 3) = 3 and @activityType is null
	begin
		set @moocQuery = N'
			select 
				' + @userDetailsColumns + '
				' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
				' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
				tmp.language ' + @languageHeaderAlias + ',
				tmp.moduleName ' + @moduleNameHeaderAlias + ',
				tmp.moduleType ' + @moduleTypeHeaderAlias + ',
				tmp.provider ' + @providerHeaderAlias +',
				tmp.activityType ' + @activityTypeHeaderAlias + ',
				tmp.activityName ' + @activityNameHeaderAlias + ',
				tmp.moduleStatus ' + @activityStatusHeaderAlias + ',
				tmp.duration ' + @durationHeaderAlias + ',
				' + iif(@isReport = 1, 'iif(tmp.timeSpent < 1 and tmp.timeSpent > 0, ''< 1 Minute'', cast(tmp.timeSpent as nvarchar(150))) [Time Spent (mins)]', 'tmp.timeSpent') + ',
				cast( SWITCHOFFSET(tmp.enrolledOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias + ',
				cast( SWITCHOFFSET(tmp.completedOn, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias + '
				' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
			from 
			(
				select
					isnull(Constants_Language.Language_Name, ''English'') language,
					null activityType,
					null activityName,
					''' + @moocTerminology + ''' moduleType,
					Modules.Module_Name moduleName,
					MOOC_PARTNERS.Partner_Name provider,
					cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as timeSpent,
					Module_Audiences.User_Id,
					case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)
					then ''Completed''
					when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)
					then ''In Progress''
					else
					''Not Started''
					end as moduleStatus,
					CAST(Modules.Module_Est_Time/60.0 as decimal(18,2))  as duration,
					Module_Audiences.Published_On enrolledOn,
					Module_Audiences.Completed_On completedOn
				from Module_Audiences
				inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
				inner join MOOC_Course_Catalog on MOOC_Course_Catalog.MOOC_Course_ID = Modules.Module_LessonId
				inner join MOOC_PARTNERS on MOOC_PARTNERS.Partner_Id = MOOC_Course_Catalog.Partner_Id
				left join Constants_Language
					on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)
				where Modules.Module_Type=3 -- MOOC
				and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
				and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
				' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '
			) as tmp
			INNER JOIN Users on tmp.User_Id = Users.User_Id
			LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
			' + iif(@whereQuery <> '', ' where ', '') + @whereQuery + '
		'
	end
	else set @moocQuery = @dummySelectQuery

	set @query = N'
		select 
			' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount,', '') + '
			*
		from (
			( ' + @artifactQuery + ' ) union all
			( ' + @iltPrePostQuery + ' ) union all
			( ' + @iltQuery + ' ) union all
			( ' + @spQuery + ' ) union all
			( ' + @moocQuery + ' )
		) as result ' +
		iif(@isReport = 1,
			' order by [User Name] ', 
			'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
		) + '
	';
	exec(@query)
	
END
GO


---- End of Script 21


IF OBJECT_ID ('User_Meta_Data_Archive', 'U') IS NULL
BEGIN
select top 0 * into User_Meta_Data_Archive from User_Meta_Data

ALTER TABLE User_Meta_Data_Archive add Archived_On DATETIME
END

GO

IF OBJECT_ID ('Skill_Users_Mapping_Archive', 'U') IS NULL
BEGIN
select top 0 * into Skill_Users_Mapping_Archive from Skill_Users_Mapping

ALTER TABLE Skill_Users_Mapping_Archive add Archived_On DATETIME
END

GO

IF OBJECT_ID ('Journey_User_Summary_Archive', 'U') IS NULL
BEGIN
select top 0 * into Journey_User_Summary_Archive from Journey_User_Summary

ALTER TABLE Journey_User_Summary_Archive add Archived_On DATETIME
END

GO

IF COL_LENGTH('Users', 'Is_Archived') IS NULL
BEGIN
	ALTER TABLE Users 
    ADD Is_Archived BIT NULL
END

GO

IF COL_LENGTH('Users_DELETED', 'Is_Archived') IS NULL
BEGIN
	ALTER TABLE Users_DELETED 
    ADD Is_Archived BIT NULL
END
GO










---- End of Script 22


CREATE OR ALTER PROCEDURE [dbo].[ArchiveUser]
@userId INT
AS

BEGIN

DECLARE @now datetime = GETUTCDATE();

BEGIN TRY
 
BEGIN TRANSACTION

        INSERT INTO Module_Audiences_Archive
                ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On, Started_On, Last_Accessed_On, Average_Score,Archival_Type )
        SELECT Module_Audiences.Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now, Started_On, Last_Accessed_On, Average_Score, 2 -- Module-Archival
        FROM Module_Audiences
        where User_Id = @userId

        -- Participant_Activity_Engagement_Analytics
        INSERT INTO Participant_Activity_Engagement_Analytics_Archive
				 ( Participant_Id, Participant_Session_Id, Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, Updated_On,Archived_On )
			SELECT Participant_Id, Participant_Session_Id, Participant_Activity_Engagement_Analytics.Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata,Updated_On, @now
        FROM  Participant_Activity_Engagement_Analytics
        Where Participant_Id = @userId

        DELETE Participant_Activity_Engagement_Analytics
        FROM  Participant_Activity_Engagement_Analytics
        where Participant_Id = @userId

        -- Learner_Activity_Completion
        INSERT INTO Learner_Activity_Completion_Archive
				 ( Activity_Id, User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent, Updated_On, Archived_On )
			SELECT Learner_Activity_Completion.Activity_Id, Learner_Activity_Completion.User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent,Updated_On,  @now
        FROM  Learner_Activity_Completion
        where User_Id = @userId

        DELETE Learner_Activity_Completion
        FROM  Learner_Activity_Completion
        where User_Id = @userId

        -- Learner_Activity_Analytics
        INSERT INTO Learner_Activity_Analytics_Archive
                ( Analytics_Id, User_Id, Activity_Id, Start_Time, End_Time, Meta_Data, Is_Accessed_Online, Updated_On, Archived_On )
        SELECT Analytics_Id, Learner_Activity_Analytics.User_Id, Learner_Activity_Analytics.Activity_Id, Start_Time, End_Time, Meta_Data, Is_Accessed_Online, Updated_On, @now
        FROM  Learner_Activity_Analytics
        where User_Id = @userId

        DELETE Learner_Activity_Analytics
        FROM  Learner_Activity_Analytics
        where User_Id = @userId

        -- Learner_Module_Summary
        INSERT INTO Learner_Module_Summary_Archive
				 ( Module_Id, User_Id, Completed_Activities, Updated_On, Archived_On )
			SELECT Learner_Module_Summary.Module_Id, Learner_Module_Summary.User_Id, Completed_Activities,Updated_On, @now
        FROM  Learner_Module_Summary
        where User_Id = @userId

        DELETE Learner_Module_Summary
        FROM  Learner_Module_Summary
        where User_Id = @userId

        -- Quiz_Participants
        INSERT INTO Quiz_Participants_Archive
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, @now, Timespent
        FROM  Quiz_Participants
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participants
        FROM  Quiz_Participants
        WHERE Participant_User_Id = @userId 

        -- Quiz_Participant_Answers
        INSERT INTO Quiz_Participant_Answers_Archive
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On,Archived_On, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings,Updated_On, @now, Participant_Answer_Data
        FROM  Quiz_Participant_Answers
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participant_Answers
        FROM  Quiz_Participant_Answers
        WHERE Participant_User_Id = @userId 

        -- Quiz_Participants_Past_Attempts 
        INSERT INTO Quiz_Participants_Past_Attempts_Archive
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent, Attempt_Number )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status,Updated_On, @now, Timespent, Attempt_Number
        FROM  Quiz_Participants_Past_Attempts
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participants_Past_Attempts
        FROM  Quiz_Participants_Past_Attempts
        WHERE Participant_User_Id = @userId 

        -- Quiz_Participant_Answers_Past_Attempts
        INSERT INTO Quiz_Participant_Answers_Past_Attempts_Archive
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On,Archived_On, Attempt_Number, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings,Updated_On, @now, Attempt_Number, Participant_Answer_Data
        FROM  Quiz_Participant_Answers_Past_Attempts
        WHERE Participant_User_Id = @userId 

        DELETE Quiz_Participant_Answers_Past_Attempts
        FROM  Quiz_Participant_Answers_Past_Attempts
        WHERE Participant_User_Id = @userId 

        -- Question_User_Responses 
        INSERT INTO Question_User_Responses_Archive
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On,Archived_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData,Question_User_Responses.Updated_On, @now
        FROM  Question_User_Responses
        WHERE Question_User_Responses.User_Id = @userId

        DELETE Question_User_Responses
        FROM  Question_User_Responses
        WHERE Question_User_Responses.User_Id = @userId

        -- Assignment_Participants
        INSERT INTO Assignment_Participants_Archive
				 ( Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On,Archived_On )
			SELECT Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On,@now
        FROM Assignment_Participants
        WHERE Participant_User_Id = @userId 

        DELETE Assignment_Participants
        FROM Assignment_Participants
        WHERE Participant_User_Id = @userId 


        -- User_Certificates
        INSERT INTO User_Certificates_Archive
				 ( User_Certificate_Id, User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, Updated_On,Archived_On, MetaData, Certificate_PDF_Url )
			SELECT User_Certificate_Id, User_Certificates.User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until,Updated_On, @now, MetaData, Certificate_PDF_Url
        FROM User_Certificates
        WHERE User_Id = @userId

        DELETE User_Certificates
        FROM User_Certificates
        WHERE User_Id = @userId





        DELETE ma from Module_Audiences ma where User_Id = @userId



        INSERT INTO Journey_User_Module_Sequencing_Archive
        (Journey_Module_Key,Journey_Id,User_Id,Module_Start_Date,Module_End_Date,Updated_On,MetaData,Archived_On)
        SELECT Journey_User_Module_Sequencing.Journey_Module_Key,Journey_User_Module_Sequencing.Journey_Id,User_Id,Module_Start_Date,Module_End_Date,Journey_User_Module_Sequencing.Updated_On,MetaData,@now from Journey_User_Module_Sequencing 
        where User_Id = @userId

        DELETE jums from Journey_User_Module_Sequencing jums
        where User_Id = @userId

        INSERT INTO Activity_View_Log_Archive 
                (Activity_Id,User_Id,Allowed_View_Count,Updated_On,Archived_On)
        SELECT Activity_View_Log.Activity_Id,User_Id,Allowed_View_Count,Updated_On, @now
        FROM Activity_View_Log
        where User_Id = @userId

        DELETE Activity_View_Log
        FROM Activity_View_Log
        where User_Id = @userId

        -- Leaderboard log --
        INSERT INTO [dbo].[Leaderboard_Log_Archive]
        ([User_Id],[Event_Identifier],[Event_Date],[Event_Entity_Id],[Points_Earned],[Points_MetaData],[Updated_On],[Skill_Id],[Archived_On])
        SELECT [User_Id],[Event_Identifier],[Event_Date],[Event_Entity_Id],[Points_Earned],[Points_MetaData],[Updated_On],[Skill_Id],@now
        FROM [dbo].[Leaderboard_Log]
        where User_Id = @userId

        DELETE FROM Leaderboard_Log where User_Id = @userId

        INSERT INTO [dbo].[User_Meta_Data_Archive]
        ([User_Id],[Field_Id],[Field_Value],[Updated_On],[Archived_On])
        SELECT [User_Id],[Field_Id],[Field_Value],[Updated_On],@now
        FROM [dbo].[User_Meta_Data]
        where User_Id = @userId

        DELETE FROM User_Meta_Data where User_Id = @userId

		INSERT INTO [dbo].[Skill_Users_Mapping_Archive]
        ([Skill_ID],[User_Id],[User_Context_Id],[Is_User_Self_Enrolled],[Updated_On]
           ,[Skill_User_Role_Name],[Current_Competency_Level],[Current_Skill_Score]
           ,[Previous_Skill_Score],[Skill_Score_Updated_On],[Archived_On])
		SELECT [Skill_ID],[User_Id],[User_Context_Id],[Is_User_Self_Enrolled]
		,[Updated_On],[Skill_User_Role_Name],[Current_Competency_Level]
		,[Current_Skill_Score],[Previous_Skill_Score],[Skill_Score_Updated_On],@now
		FROM [dbo].[Skill_Users_Mapping]
		where User_Id = @userId

		DELETE FROM [Skill_Users_Mapping] where User_Id = @userId

		INSERT INTO [dbo].[Journey_User_Summary_Archive]
        ([Journey_Id],[User_Id],[Learning_Items_Assigned],[Learning_Items_Completed]
		  ,[Learning_Items_Count],[Is_Complete],[Archived_On])
		SELECT [Journey_Id],[User_Id],[Learning_Items_Assigned]
		,[Learning_Items_Completed],[Learning_Items_Count],[Is_Complete],@now
		FROM [dbo].[Journey_User_Summary]
		where User_Id = @userId

		DELETE FROM [Journey_User_Summary] where User_Id = @userId

        DELETE FROM UDF_Summary where User_Id = @userId

        UPDATE Users set Is_Archived = 1,Updated_On = GETUTCDATE() where User_Id = @userId


        
       COMMIT TRANSACTION;

END TRY

BEGIN CATCH 

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW


END CATCH
END

GO
---- End of Script 23


CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null,
@excludePastDueModules BIT = 0
AS  
  
BEGIN  
  
--DROP TABLE IF EXISTS #tblSPModules
--DROP TABLE IF EXISTS #tblLiveModules
--DROP TABLE IF EXISTS #tblILTModules
--DROP TABLE IF EXISTS #tblMoocModules
--DROP TABLE IF EXISTS #tblAccessibleModules
--DROP TABLE IF EXISTS #tblDefaultSorted
--DROP TABLE IF EXISTS #tblFinalResult
--DROP TABLE IF EXISTS #allModulesToFilter
--DROP TABLE IF EXISTS #applicableFilters
--DROP TABLE IF EXISTS #FilteredSkillIds
--DROP TABLE IF EXISTS #tblIncompleteModuleIds
--DROP TABLE IF EXISTS #tblIncompleteSPModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteLiveModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteMoocModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteILTModuleDetails

create table #tblIncompleteModuleIds
(
	Module_Id int
)

create table #tblIncompleteSPModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_Metadata nvarchar(max),
	Module_Due_Date datetime
)

create table #tblIncompleteLiveModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_State int,
	Module_Metadata nvarchar(max)
)

create table #tblIncompleteMoocModuleDetails
(
	Module_Id int,
	Module_Type int
)

create table #tblIncompleteILTModuleDetails
(
	Module_Id int,
	Module_Type int
)

CREATE TABLE #tblAccessibleModules  
(  
 moduleId INT,
 moduleType INT,
 modulePriority INT, -- 1 - ILT, 2 - Live, 3 - SP, 4 - MOOC  
 dueDate DATETIME,
 lastAccessedOn DATETIME, 
 enrolledOn DATETIME  
);  

CREATE TABLE #tblSPModules 
(  
 moduleId INT,
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #tblLiveModules  
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME, 
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

CREATE TABLE #tblILTModules  
( 
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);

CREATE TABLE #tblMoocModules  
(  
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #FilteredSkillIds  
(  
	Skill_Id INT 
)

insert into #tblIncompleteModuleIds
select Module_Id from Module_Audiences where User_Id = @userId and Is_Complete = 0

-- All SkillIds or if @forSkills is provided only @forSkills or if @excludeSkills is provided SkillIds excluding @excludeSkills from either all skills or @forSkills will be inserted below.

insert into #FilteredSkillIds
select Skill_Id from Skills
LEFT JOIN
(
	select value as forSkillId from STRING_SPLIT(@forSkills,',')
)forSkills ON Skills.Skill_Id = forSkills.forSkillId
LEFT JOIN
(
	select value as excludeSkillId  from STRING_SPLIT(@excludeSkills,',')
)excludeSkills on Skills.Skill_Id = excludeSkills.excludeSkillId
where (@forSkills is null or forSkillId is not null) and (@excludeSkills is null or excludeSkillId is null)

insert into #tblIncompleteSPModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_Metadata,Module_Due_Date from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 1 and Module_State IN (2,4)

insert into #tblIncompleteLiveModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_State,Module_Metadata from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 2

insert into #tblIncompleteMoocModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 3

insert into #tblIncompleteILTModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 4 and Module_State IN (2,4,3)

Insert Into #tblSPModules
 Select ma.Module_Id, 
    Incomp.Module_Type as moduleType,
 3 as modulePriority,
 ma.Completion_Due_Date AS dueDate,
 last_accessed_on
 AS lastAccessedOn,
 ma.Published_On as enrolledOn
 from #tblIncompleteSPModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where 
 ma.User_Id = @userId AND
 (
	 (
		 (
			 @excludePastDueModules = 0
			 OR
			 @excludePastDueModules = 1 AND ma.Completion_Due_Date > GETUTCDATE()
		 )
		 AND
		 (
		 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
		 ISJSON(Incomp.Module_Metadata) = 0   
		 OR 
			(
			(Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' AND LEN(Incomp.Module_Metadata) > 0)
			AND
			(
			(
			CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 1 AND 
			(
			 (CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE()) 
			  OR   
			  Incomp.Module_Due_Date >= GETUTCDATE()  
			)  
		  )  
		  OR 
			(
				JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') IS NULL 
				OR
				CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 0
			)  
		  )  
		  )  
		 ) 
	)
)

Insert Into #tblLiveModules  
Select ma.Module_Id,  
 Incomp.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (Incomp.Module_Metadata IS NOT NULL AND LEN(Incomp.Module_Metadata) > 0) AND  
  ISJSON(Incomp.Module_Metadata) > 0 AND   
  (JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') IS NOT NULL)
 )  
 THEN
 TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from #tblIncompleteLiveModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id 
 where 
 ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
 ISJSON(Incomp.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(Incomp.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(Incomp.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1) 
  OR  
    ( 
    ((Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' 
    AND LEN(Incomp.Module_Metadata) > 0)   
    AND ISJSON(Incomp.Module_Metadata) > 0)
    AND TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND Incomp.Module_State = 1 
    )  
   ))
   
Insert Into #tblMoocModules  
Select ma.Module_Id,  
    Incomp.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate, 
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from #tblIncompleteMoocModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where  
  ma.User_Id = @userId
  
Insert Into #tblILTModules 
Select cmu.Module_Id,  
     Incomp.Module_Type as moduleType, 
     1 as modulePriority,  
     CASE WHEN @excludePastDueModules = 0
	 THEN mb.Batch_Start_Date
	 ELSE mb.Batch_End_Date END as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn  
 from #tblIncompleteILTModuleDetails as Incomp
 join Classroom_Module_Users AS cmu  on Incomp.Module_Id = cmu.Module_id
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id   
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id 
  where 
	 (
		 (@excludePastDueModules = 0 
		 OR (@excludePastDueModules = 1 AND mb.Batch_End_Date > GETUTCDATE())
		 )
		 AND
		 (ma.User_Id = @userId AND  
		 (  
		  --Draft and Completed
		(cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR
		  (  
		   cmu.isSurveyAvailable = 1 AND 
		   cmu.isSurveyAttended = 0 AND  
		   cmu.Attendance_status = 'present'
		  ) 
		 ))
	 )

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME 
);  

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

INSERT INTO #allModulesToFilter
select * from #tblSPModules
union
select * from #tblLiveModules
union
select * from #tblILTModules
union
select * from #tblMoocModules

SET @totalModuleCount = (Select Count(moduleId) from #allModulesToFilter);

DECLARE @currentDateTime DATETIME;
SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
PRINT @currentDateTime	

--Applicable Filters
CREATE TABLE #applicableFilters
(
FilterSection varchar(1000),
FilterName varchar(1000),
FilterValueId int,
FilterCount int
);

--Getting applicable filters
--IF(@offSet=0 AND @rowCount>1)
--BEGIN
--Module Type FilterSection
DECLARE @countoffilter int =0;
DECLARE @tmpCount int=0;

INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
SELECT 'moduleType',moduleType,moduleType,Count(moduleId)
FROM #allModulesToFilter GROUP BY moduleType;

--ModuleProvider FilterSection
--Module Providers for mooc modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=3);--to check whether mooc filter is applicable

IF(@tmpCount>0)
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	Select DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',COUNT(mcc.MOOC_Course_ID) from MOOC_Partners as mp
	inner join MOOC_Course_Catalog as mcc on mp.Partner_Id=mcc.Partner_ID
	AND mcc.MOOC_Course_ID IN (select Module_LessonId FROM Modules where Module_Id IN  (Select moduleId from #allModulesToFilter))
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	
--Module Providers for selfpaced modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=1);
DECLARE @tblSPModulePartners table (Module_ID INT, ModuleCourseType INT);
IF(@tmpCount>0)
BEGIN
	SET @tmpCount=0;
	INSERT INTO @tblSPModulePartners
	select Module_ID,
			ModuleCourseType
			from Modules
			CROSS APPLY OPENJSON(Module_Metadata) WITH(moduleCourseType INT '$.moduleCourseType')
			WHERE Module_ID IN (SELECT moduleId from #allModulesToFilter WHERE moduleType=1)  AND moduleCourseType>100 AND Module_Metadata!='' AND LEN(Module_MetaData)>0;

	Select @tmpCount=count(*) from @tblSPModulePartners;
	IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	SELECT DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',Count(Module_ID)
	FROM MOOC_Partners as mp
	inner join @tblSPModulePartners as spm on mp.Partner_Id=spm.ModuleCourseType
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	END
END

--Skills FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT s.Skill_Name,s.Skill_Id,'skills',Count(Module_ID) FROM Skills as s
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY s.Skill_Name,s.Skill_ID;

--Due Date Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Past Due Date','dueDate',-1,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','dueDate',2,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Tomorrow','dueDate',3,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 7 days','dueDate',10,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 30 days','dueDate',11,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 90 days','dueDate',12,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 180 days','dueDate',13,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 365 days','dueDate',14,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days','dueDate',15,@tmpCount);
	SET @tmpCount=0;
	END
	
--Enrolled Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Yesterday','enrolledDate',1,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','enrolledDate',2,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 7 days','enrolledDate',4,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 30 days','enrolledDate',5,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 90 days','enrolledDate',6,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 180 days','enrolledDate',7,@tmpCount)
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 365 days','enrolledDate',8,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days ago','enrolledDate',9,@tmpCount);
	SET @tmpCount=0;
	END
SET @tmpCount=0;

--Check for in progress, not started and insert
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0);
	
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',1,@tmpCount);
		SET @tmpCount=0;
	END
	
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0);
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',0,@tmpCount);
		SET @tmpCount=0;
	END	
--END

--Filter initializations to filter out modules

--Module types
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

--Module providers
DECLARE @tblFilterModuleProviders table(Module_Provider int);
IF (@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
BEGIN
	insert into @tblFilterModuleProviders SELECT Item FROM UTIL_SplitString(@moduleProviders,',');
END

--Skill Ids
DECLARE @tblFilterSkillIds table(Skill_ID int);
IF (@skills IS NOT NULL and LEN(@skills) > 0)
BEGIN
	insert into @tblFilterSkillIds SELECT Item FROM UTIL_SplitString(@skills,',');
END

--Status
DECLARE @tblFilterStatus table(Status int);
IF (@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	insert into @tblFilterStatus SELECT Item FROM UTIL_SplitString(@status,',');
END

--Enrolled Periods
DECLARE @tblFilterEnrollPeriods table(EnrollPeriods int);
IF (@enrolledPeriods IS NOT NULL and LEN(@enrolledPeriods) > 0)
BEGIN
	insert into @tblFilterEnrollPeriods SELECT Item FROM UTIL_SplitString(@enrolledPeriods,',');
END

--Due Periods
DECLARE @tblFilterDuePeriods table(DuePeriods int);
IF (@duePeriods IS NOT NULL and LEN(@duePeriods) > 0)
BEGIN
	insert into @tblFilterDuePeriods SELECT Item FROM UTIL_SplitString(@duePeriods,',');
END

DECLARE @tblEnrolledModuleIds table(moduleId int);
DECLARE @tblDueModuleIds table(moduleId int);
DECLARE @tblModuleProviderFilterIds table(moduleId int);

--Deleting Filtered values from #allModulesToFilter
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);
IF(@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
	BEGIN
		INSERT INTO @tblModuleProviderFilterIds Select moduleId from #allModulesToFilter AS am inner join Modules as m on am.moduleId=m.Module_ID
														inner join MOOC_Course_Catalog AS mcc on mcc.MOOC_Course_ID=m.Module_LessonId
														inner join MOOC_Partners as mp on mp.Partner_ID=mcc.Partner_ID
														AND mcc.Partner_ID IN (Select Module_Provider from @tblFilterModuleProviders)
		INSERT INTO @tblModuleProviderFilterIds 
		SELECT Module_ID FROM Modules 
		WHERE  Module_ID IN (SELECT moduleId FROM #allModulesToFilter)
		AND    Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0
		AND    JSON_VALUE(Module_Metadata, '$.moduleCourseType') IN (SELECT Module_Provider FROM @tblFilterModuleProviders);
		DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblModuleProviderFilterIds);
	END

IF(@skills IS NOT NULL and LEN(@skills) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from #allModulesToFilter as m inner join Modules as mod on mod.Module_ID=m.moduleId 
														inner join Skills as s on mod.Skill_ID=s.Skill_ID
														AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	
IF(@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	IF(LEN(@status)=1)
	BEGIN
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=1)) --In Progress
			BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
																AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0));
			END
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=0)) --Not Started
		BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
															AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0));
		END
	END	
END

IF(@enrolledPeriods IS NOT NULL AND LEN(@enrolledPeriods)>0)
BEGIN
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=1)) --YESTERDAY
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=2)) --Today
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=4)) --LAST 7 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=5)) --LAST 30 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=6)) --LAST 90 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=7)) --LAST 180 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=8)) --LAST 365 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=9)) --Greater than 365 Days ago
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblEnrolledModuleIds);
END

IF(@duePeriods IS NOT NULL AND LEN(@duePeriods)>0)
BEGIN
	IF(@excludePastDueModules = 0 AND EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=2)) --Today
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=3)) --Tomorrow
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=10)) --Next 7 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND  DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=11)) --Next 30 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=12)) --Next 90 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=13)) --Next 180 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=14)) --Next 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=15)) --Greater than 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;

	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblDueModuleIds);
END

SET @filteredModulesCount = (Select Count(moduleId) from #allModulesToFilter); 
--
IF @sortColumn = 0  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules   
  union  
  Select * from #tblLiveModules 
  union  
  Select * from #tblILTModules  Order By dueDate,modulePriority ASC
  
INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn ASC ;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
END  
ELSE
BEGIN
	INSERT INTO  
	 #tblAccessibleModules  	
	  Select * from #tblSPModules
	  union  
	  Select * from #tblLiveModules  
	  union  
	  Select * from #tblILTModules  
	  union  
	  Select * from #tblMoocModules 

	--Filtering out results based on filter
	DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);
	-- Sort by Due Date  
	IF @sortColumn = 1  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	END  
END

select   
moduleId,  
moduleType,  
modulePriority,  
dueDate,  
lastAccessedOn,  
enrolledOn,  
(  
 select TOP 1  
 Module_ID as moduleId,  
 Enrollment_Type as enrollmentType,  
 Audience_Metadata as audienceMeta,  
 Participation_Log as participationLog,  
 Completion_Percentage as completionPercentage,  
 Is_Complete as isCompleted,  
 Completion_Due_Date as completionDueDate,  
 Published_On as publishedDate,  
 Updated_On as updatedOn  
 from Module_Audiences where Module_Id = moduleId and User_Id = @userId  
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleAudienceJSON,  
(  
 select TOP 1  
 Module_Type as moduleType,  
 Module_LessonId as lessonId,  
 Module_ID as moduleId,  
 Module_Name as name,  
 Module_Activity_Count as activityCount,  
 Module_Metadata as metaInformation,  
 Module_Due_Date as moduleDueDate,  
 Module_State as state,  
 Skill_ID as skillId,  
 Module_Description as description,  
 Module_Auto_Publish as autoPublish,  
 Allow_Self_Enrollment as allowSelfEnrollment,
 Module_Image_URL as imageUrl  
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 mpq.Prerequesite_Module_Id as PrerequesiteModuleId,  
 mpq.Module_Id as ModuleId,
 m.Module_Name as name,
 ma.Is_Complete as isComplete
 from Module_Prerequisites mpq
 JOIN Modules m on mpq.Prerequesite_Module_Id = m.Module_ID
 LEFT JOIN Module_Audiences ma on mpq.Prerequesite_Module_Id = ma.Module_ID and ma.User_Id = @userId
 where mpq.Module_Id = moduleId
 FOR JSON PATH  
) as modulePrerequisitesJSON,  
(  
 select  
 Module_Activities_Mapping.Activity_ID as activityId,  
 cast  
 (  
 case   
 when exists (select 1 from Learner_Activity_Completion where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = @userId and Is_Complete = 1) then 1  
 else 0  
 end  
 as bit) as isConsumed,  
 Activity_Type_ID as activityType  
 from Module_Activities_Mapping inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID  
 where Module_Id = moduleId   
 FOR JSON PATH  
) as activitiesJSON,  
(  
 select TOP 1  
 Program_Id as programId,  
 Skill_Name as name  
 from Modules inner join Skills on Modules.Skill_Id = Skills.Skill_Id  
 where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleSkillJSON  
from #tblFinalResult ORDER BY Id  

SELECT * FROM #applicableFilters;
END    
GO
---- End of Script 24


CREATE OR ALTER PROCEDURE [dbo].[GetHomePageAnalyticsSummaryForLearner]
	@userId INT,
	@enrolledModulesCount INT OUTPUT,
	@completedModulesCount INT OUTPUT,
	@missedModulesCount INT OUTPUT,
	@timeSpentMinutes INT OUTPUT,
	@enrolledSkillCount INT OUTPUT,
	@pushedSkillCount INT OUTPUT,
	@pulledSkillCount INT OUTPUT,
	@confirmedTeamsCount INT OUTPUT,
	@buzzPostsPosted INT OUTPUT,
	@certificatesEarnedCount INT OUTPUT
AS
BEGIN

DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)

DECLARE @fullDayHours DECIMAL = 8;

DECLARE @excludeMissedModulesInTodo BIT = (SELECT JSON_VALUE(Setting_Value,'$.clientDefaults.excludePastDueModulesInTodo') FROM Application_Settings  WHERE Setting_Id = 42)

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

-- ArtifactTimeSpent refers to Artifact Learning Hours here. 
-- The estimated duration of the artifact is considered if the time spent by the user is greater than the estimated time for the artifact.
DECLARE @artifactTimeSpentMinutes INT = 0;
-- Check whether artifact is enabled and then get the artifact time spent
IF (select JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') from Application_Settings where Setting_Id = 44) = 'true' 
BEGIN
	select  
		@artifactTimeSpentMinutes = isnull(
			sum(
				case when Artifacts.Estimated_Duration_Seconds < Artifact_Audiences.Cumulative_Time_Spent then
					Artifacts.Estimated_Duration_Seconds
				else 
					Artifact_Audiences.Cumulative_Time_Spent
				end
			) / 60, 0
		)
		from Artifact_Audiences
		inner join Artifacts on Artifacts.Artifact_Id = Artifact_Audiences.Artifact_Id
		where user_id = @userId
END

-- Module Related Analytics
--DROP TABLE IF EXISTS #tblSelfPacedModules
--DROP TABLE IF EXISTS #tblClassRoomModules
--DROP TABLE IF EXISTS #tblUserModuleDetails

CREATE TABLE #tblClassRoomModules
(
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT,
	Attendance INT
)

CREATE TABLE #tblSelfPacedModules
(
	Module_Id INT,
	Estimated_Duration INT
)

CREATE TABLE #tblUserModuleDetails
(
	Module_Id INT,
	Module_Type INT,
	Module_Due_Date DATETIME,
	Completion_Due_Date DATETIME,
	Module_Metadata NVARCHAR(MAX),
	Module_State INT,
	Module_Est_Time INT,
	Audience_Metadata NVARCHAR(MAX),
	Is_Complete BIT,
	Completion_Percentage FLOAT,
	Cumulative_Time_Spent INT
)

insert into #tblUserModuleDetails
select
distinct Module_Audiences.Module_Id,
Module_Type,
Module_Due_Date,
Completion_Due_Date,
Module_Metadata,
Module_State,
Module_Est_Time,
Audience_Metadata,
Is_Complete,
Completion_Percentage,
Cumulative_Time_Spent
from Module_Audiences
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
where User_Id = @userId
and 
(
	Module_State = 2 or Module_State = 4
	or 
	(
		(Module_State = 3 or Module_State = 2) 
		and Module_Type = 4
	)
	or 
	(
		(Module_State = 1 or Module_State =  2)
		and
		Module_Type = 2
	)
)

insert into #tblClassRoomModules
select Module_Id,cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int),
(
	select TOP 1 Batch_Status from Module_Batches where  Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) 
)batchStatus
,
(
	select TOP 1 1 as attendance from Classroom_Module_Session_Users where Module_Id = #tblUserModuleDetails.Module_Id and User_Id = @userId and Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) and Attendance_Status = 1
) 
from #tblUserModuleDetails
where
Module_Type = 4

insert into #tblSelfPacedModules
select
#tblUserModuleDetails.Module_Id,
SUM(Estimated_Duration/60) as Estimated_Duration
from #tblUserModuleDetails
inner join Module_Activities_Mapping on #tblUserModuleDetails.Module_Id = Module_Activities_Mapping.Module_Id
inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id 
inner join Activities on Learner_Activity_Completion.Activity_Id = Activities.Activity_Id
where 
User_Id = @userId
and Module_Type = 1
group by #tblUserModuleDetails.Module_Id

select 
@enrolledModulesCount = COUNT(#tblUserModuleDetails.Module_Id),
@completedModulesCount = COUNT(case when Is_Complete = 1 then 1 else null end),
@missedModulesCount = COUNT
(
	case when Is_Complete <> 1 
	then
		case when Module_Type = 1
		then
			case when --SP Modules locked after due date, and due date is before current time, is considered Missed
				Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and cast(JSON_VALUE(Module_Metadata,'$.isDueLockNeeded') as bit) = 1
				and Module_Due_Date is not null and DATEDIFF(day,Module_Due_Date,GETUTCDATE()) > 0
			then 
				1
			WHEN 
			(@excludeMissedModulesInTodo = 1 AND Completion_Due_Date < GETUTCDATE())
			THEN
			 1
			else
				null
			end
		when Module_Type = 2
		then
			 case when
				Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and
				(
					(Module_State = 2 and cast(JSON_VALUE(Module_Metadata,'$.recordSession') as bit) = 0 and Completion_Percentage < 80) -- Completed Live Modules locked where learner has attended less than 80% and recording is not available
					or
					(Module_State = 1 and DATEDIFF(minute,GETUTCDATE(),cast(JSON_VALUE(Module_Metadata,'$.scheduledDate') as datetime)) < 60) -- when a trainer has forgot to start the session with-in an hour from scheduled time it should get rescheduled. From learner pperspective this will be a missed module
				)
				then
					1
				else
					null
				end
		when Module_Type = 4
		then
			case when Batch_Status = 3 and (attendance is null or attendance = 1) then 1 else null end -- Completed ILT Modules where the user's batch attendance is not marked or where he is. marked as absent.
		else
			null
		end
	else
	null
	end
),
@timeSpentMinutes = 
(
	ISNULL
	(
		SUM
		(
			case 
				when Module_Type = 1 then NULLIF(Estimated_Duration,0)
				when Module_Type = 2 and Is_Complete = 1 and Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,'$.actualSessionDuration'),JSON_VALUE(Module_Metadata,'$.sessionDuration')) as decimal(18,2)),0)
				when Module_Type = 4 and Is_Complete = 1 and Audience_Metadata is not null and Audience_Metadata <> '' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(#tblUserModuleDetails.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,'$.batchId'),0) as int),@timeZone,@fullDayHours),0)
				when Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
				when Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Completion_Percentage/Module_Est_Time) * 100 as int)
			else 
				null 
			end
		)
	,0)
	+
	ISNULL
	(
		(
			select TOP 1 cast(JSON_VALUE(ISNULL(NULLIF(User_Preference,''),'{}'),'$.unEnrolledModulesCumulativeTimeSpent') as int) from User_Preference where User_Id = @userId
		)
	,0)
)
from #tblUserModuleDetails
left join #tblSelfPacedModules on #tblUserModuleDetails.Module_Id = #tblSelfPacedModules.Module_Id
left join #tblClassRoomModules on #tblUserModuleDetails.Module_Id = #tblClassRoomModules.Module_Id

set @timeSpentMinutes = @timeSpentMinutes + @artifactTimeSpentMinutes

-- Skill Related Analytics
select 
@enrolledSkillCount = COUNT(Skill_ID),
@pulledSkillCount = COUNT(case when Is_User_Self_Enrolled = 1 then 1 else null end),
@pushedSkillCount = COUNT(case when ISNULL(Is_User_Self_Enrolled,0) = 0 then 1 else null end)
from
Skill_Users_Mapping
where User_Id = @userId and User_Context_Id = 2


-- Team Count
select
@confirmedTeamsCount = COUNT(Teams.Team_Id)
from
Teams inner join Team_Members on Teams.Team_Id = Team_Members.Team_Id
where Member_Id = @userId and Is_Disabled <> 1 and Member_Status = 2

-- BuzzPosts posted count
select
@buzzPostsPosted = COUNT(BuzzPost_Id) from BuzzPosts
where Created_By = @userId and Status <> 1

-- Certificates earned
select
@certificatesEarnedCount = COUNT(User_Certificate_Id)
from
User_Certificates
where User_Id = @userId

END

GO

---- End of Script 25


CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null,
@excludePastDueModules BIT = 0
AS  
  
BEGIN  
  
--DROP TABLE IF EXISTS #tblSPModules
--DROP TABLE IF EXISTS #tblLiveModules
--DROP TABLE IF EXISTS #tblILTModules
--DROP TABLE IF EXISTS #tblMoocModules
--DROP TABLE IF EXISTS #tblAccessibleModules
--DROP TABLE IF EXISTS #tblDefaultSorted
--DROP TABLE IF EXISTS #tblFinalResult
--DROP TABLE IF EXISTS #allModulesToFilter
--DROP TABLE IF EXISTS #applicableFilters
--DROP TABLE IF EXISTS #FilteredSkillIds
--DROP TABLE IF EXISTS #tblIncompleteModuleIds
--DROP TABLE IF EXISTS #tblIncompleteSPModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteLiveModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteMoocModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteILTModuleDetails

create table #tblIncompleteModuleIds
(
	Module_Id int
)

create table #tblIncompleteSPModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_Metadata nvarchar(max),
	Module_Due_Date datetime
)

create table #tblIncompleteLiveModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_State int,
	Module_Metadata nvarchar(max)
)

create table #tblIncompleteMoocModuleDetails
(
	Module_Id int,
	Module_Type int
)

create table #tblIncompleteILTModuleDetails
(
	Module_Id int,
	Module_Type int
)

CREATE TABLE #tblAccessibleModules  
(  
 moduleId INT,
 moduleType INT,
 modulePriority INT, -- 1 - ILT, 2 - Live, 3 - SP, 4 - MOOC  
 dueDate DATETIME,
 lastAccessedOn DATETIME, 
 enrolledOn DATETIME  
);  

CREATE TABLE #tblSPModules 
(  
 moduleId INT,
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #tblLiveModules  
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME, 
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

CREATE TABLE #tblILTModules  
( 
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);

CREATE TABLE #tblMoocModules  
(  
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #FilteredSkillIds  
(  
	Skill_Id INT 
)

insert into #tblIncompleteModuleIds
select Module_Id from Module_Audiences where User_Id = @userId and Is_Complete = 0

-- All SkillIds or if @forSkills is provided only @forSkills or if @excludeSkills is provided SkillIds excluding @excludeSkills from either all skills or @forSkills will be inserted below.

insert into #FilteredSkillIds
select Skill_Id from Skills
LEFT JOIN
(
	select value as forSkillId from STRING_SPLIT(@forSkills,',')
)forSkills ON Skills.Skill_Id = forSkills.forSkillId
LEFT JOIN
(
	select value as excludeSkillId  from STRING_SPLIT(@excludeSkills,',')
)excludeSkills on Skills.Skill_Id = excludeSkills.excludeSkillId
where (@forSkills is null or forSkillId is not null) and (@excludeSkills is null or excludeSkillId is null)

insert into #tblIncompleteSPModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_Metadata,Module_Due_Date from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 1 and Module_State IN (2,4)

insert into #tblIncompleteLiveModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_State,Module_Metadata from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 2

insert into #tblIncompleteMoocModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 3

insert into #tblIncompleteILTModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 4 and Module_State IN (2,4,3)

Insert Into #tblSPModules
 Select ma.Module_Id, 
    Incomp.Module_Type as moduleType,
 3 as modulePriority,
 ma.Completion_Due_Date AS dueDate,
 last_accessed_on
 AS lastAccessedOn,
 ma.Published_On as enrolledOn
 from #tblIncompleteSPModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where 
 ma.User_Id = @userId AND
 (
	 (
		 (
			 @excludePastDueModules = 0
			 OR
			 @excludePastDueModules = 1 AND ma.Completion_Due_Date > GETUTCDATE()
		 )
		 AND
		 (
		 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
		 ISJSON(Incomp.Module_Metadata) = 0   
		 OR 
			(
			(Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' AND LEN(Incomp.Module_Metadata) > 0)
			AND
			(
			(
			CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 1 AND 
			(
			 (CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE()) 
			  OR   
			  Incomp.Module_Due_Date >= GETUTCDATE()  
			)  
		  )  
		  OR 
			(
				JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') IS NULL 
				OR
				CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 0
			)  
		  )  
		  )  
		 ) 
	)
)

Insert Into #tblLiveModules  
Select ma.Module_Id,  
 Incomp.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (Incomp.Module_Metadata IS NOT NULL AND LEN(Incomp.Module_Metadata) > 0) AND  
  ISJSON(Incomp.Module_Metadata) > 0 AND   
  (JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') IS NOT NULL)
 )  
 THEN
 TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from #tblIncompleteLiveModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id 
 where 
 ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
 ISJSON(Incomp.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(Incomp.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(Incomp.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1) 
  OR  
    ( 
    ((Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' 
    AND LEN(Incomp.Module_Metadata) > 0)   
    AND ISJSON(Incomp.Module_Metadata) > 0)
    AND TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND Incomp.Module_State = 1 
    )  
   ))
   
Insert Into #tblMoocModules  
Select ma.Module_Id,  
    Incomp.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate, 
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from #tblIncompleteMoocModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where  
  ma.User_Id = @userId
  
Insert Into #tblILTModules 
Select cmu.Module_Id,  
     Incomp.Module_Type as moduleType, 
     1 as modulePriority,  
     CASE WHEN @excludePastDueModules = 0
	 THEN mb.Batch_Start_Date
	 ELSE mb.Batch_End_Date END as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn  
 from #tblIncompleteILTModuleDetails as Incomp
 join Classroom_Module_Users AS cmu  on Incomp.Module_Id = cmu.Module_id
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id   
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id 
  where 
	 (
		 (@excludePastDueModules = 0 
		 OR (@excludePastDueModules = 1 AND mb.Batch_End_Date > GETUTCDATE())
		 )
		 AND
		 (ma.User_Id = @userId AND  
		 (  
		  --Draft and Completed
		(cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR
		  (  
		   cmu.isSurveyAvailable = 1 AND 
		   cmu.isSurveyAttended = 0 AND  
		   cmu.Attendance_status = 'present'
		  ) 
		 ))
	 )

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME 
);  

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

INSERT INTO #allModulesToFilter
select * from #tblSPModules
union
select * from #tblLiveModules
union
select * from #tblILTModules
union
select * from #tblMoocModules

SET @totalModuleCount = (Select Count(moduleId) from #allModulesToFilter);

DECLARE @currentDateTime DATETIME;
SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
PRINT @currentDateTime	

--Applicable Filters
CREATE TABLE #applicableFilters
(
FilterSection varchar(1000),
FilterName varchar(1000),
FilterValueId int,
FilterCount int
);

--Getting applicable filters
--IF(@offSet=0 AND @rowCount>1)
--BEGIN
--Module Type FilterSection
DECLARE @countoffilter int =0;
DECLARE @tmpCount int=0;

INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
SELECT 'moduleType',moduleType,moduleType,Count(moduleId)
FROM #allModulesToFilter GROUP BY moduleType;

--ModuleProvider FilterSection
--Module Providers for mooc modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=3);--to check whether mooc filter is applicable

IF(@tmpCount>0)
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	Select DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',COUNT(mcc.MOOC_Course_ID) from MOOC_Partners as mp
	inner join MOOC_Course_Catalog as mcc on mp.Partner_Id=mcc.Partner_ID
	AND mcc.MOOC_Course_ID IN (select Module_LessonId FROM Modules where Module_Id IN  (Select moduleId from #allModulesToFilter))
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	
--Module Providers for selfpaced modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=1);
DECLARE @tblSPModulePartners table (Module_ID INT, ModuleCourseType INT);
IF(@tmpCount>0)
BEGIN
	SET @tmpCount=0;
	INSERT INTO @tblSPModulePartners
	select Module_ID,
			ModuleCourseType
			from Modules
			CROSS APPLY OPENJSON(Module_Metadata) WITH(moduleCourseType INT '$.moduleCourseType')
			WHERE Module_ID IN (SELECT moduleId from #allModulesToFilter WHERE moduleType=1)  AND moduleCourseType>100 AND Module_Metadata!='' AND LEN(Module_MetaData)>0;

	Select @tmpCount=count(*) from @tblSPModulePartners;
	IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	SELECT DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',Count(Module_ID)
	FROM MOOC_Partners as mp
	inner join @tblSPModulePartners as spm on mp.Partner_Id=spm.ModuleCourseType
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	END
END

--Skills FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT s.Skill_Name,s.Skill_Id,'skills',Count(Module_ID) FROM Skills as s
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY s.Skill_Name,s.Skill_ID;

--Due Date Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Past Due Date','dueDate',-1,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','dueDate',2,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Tomorrow','dueDate',3,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 7 days','dueDate',10,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 30 days','dueDate',11,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 90 days','dueDate',12,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 180 days','dueDate',13,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 365 days','dueDate',14,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days','dueDate',15,@tmpCount);
	SET @tmpCount=0;
	END
	
--Enrolled Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Yesterday','enrolledDate',1,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','enrolledDate',2,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 7 days','enrolledDate',4,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 30 days','enrolledDate',5,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 90 days','enrolledDate',6,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 180 days','enrolledDate',7,@tmpCount)
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 365 days','enrolledDate',8,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days ago','enrolledDate',9,@tmpCount);
	SET @tmpCount=0;
	END
SET @tmpCount=0;

--Check for in progress, not started and insert
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0);
	
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',1,@tmpCount);
		SET @tmpCount=0;
	END
	
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0);
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',0,@tmpCount);
		SET @tmpCount=0;
	END	
--END

--Filter initializations to filter out modules

--Module types
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

--Module providers
DECLARE @tblFilterModuleProviders table(Module_Provider int);
IF (@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
BEGIN
	insert into @tblFilterModuleProviders SELECT Item FROM UTIL_SplitString(@moduleProviders,',');
END

--Skill Ids
DECLARE @tblFilterSkillIds table(Skill_ID int);
IF (@skills IS NOT NULL and LEN(@skills) > 0)
BEGIN
	insert into @tblFilterSkillIds SELECT Item FROM UTIL_SplitString(@skills,',');
END

--Status
DECLARE @tblFilterStatus table(Status int);
IF (@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	insert into @tblFilterStatus SELECT Item FROM UTIL_SplitString(@status,',');
END

--Enrolled Periods
DECLARE @tblFilterEnrollPeriods table(EnrollPeriods int);
IF (@enrolledPeriods IS NOT NULL and LEN(@enrolledPeriods) > 0)
BEGIN
	insert into @tblFilterEnrollPeriods SELECT Item FROM UTIL_SplitString(@enrolledPeriods,',');
END

--Due Periods
DECLARE @tblFilterDuePeriods table(DuePeriods int);
IF (@duePeriods IS NOT NULL and LEN(@duePeriods) > 0)
BEGIN
	insert into @tblFilterDuePeriods SELECT Item FROM UTIL_SplitString(@duePeriods,',');
END

DECLARE @tblEnrolledModuleIds table(moduleId int);
DECLARE @tblDueModuleIds table(moduleId int);
DECLARE @tblModuleProviderFilterIds table(moduleId int);

--Deleting Filtered values from #allModulesToFilter
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);
IF(@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
	BEGIN
		INSERT INTO @tblModuleProviderFilterIds Select moduleId from #allModulesToFilter AS am inner join Modules as m on am.moduleId=m.Module_ID
														inner join MOOC_Course_Catalog AS mcc on mcc.MOOC_Course_ID=m.Module_LessonId
														inner join MOOC_Partners as mp on mp.Partner_ID=mcc.Partner_ID
														AND mcc.Partner_ID IN (Select Module_Provider from @tblFilterModuleProviders)
		INSERT INTO @tblModuleProviderFilterIds 
		SELECT Module_ID FROM Modules 
		WHERE  Module_ID IN (SELECT moduleId FROM #allModulesToFilter)
		AND    Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0
		AND    JSON_VALUE(Module_Metadata, '$.moduleCourseType') IN (SELECT Module_Provider FROM @tblFilterModuleProviders);
		DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblModuleProviderFilterIds);
	END

IF(@skills IS NOT NULL and LEN(@skills) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from #allModulesToFilter as m inner join Modules as mod on mod.Module_ID=m.moduleId 
														inner join Skills as s on mod.Skill_ID=s.Skill_ID
														AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	
IF(@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	IF(LEN(@status)=1)
	BEGIN
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=1)) --In Progress
			BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
																AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0));
			END
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=0)) --Not Started
		BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
															AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0));
		END
	END	
END

IF(@enrolledPeriods IS NOT NULL AND LEN(@enrolledPeriods)>0)
BEGIN
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=1)) --YESTERDAY
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=2)) --Today
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=4)) --LAST 7 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=5)) --LAST 30 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=6)) --LAST 90 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=7)) --LAST 180 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=8)) --LAST 365 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=9)) --Greater than 365 Days ago
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblEnrolledModuleIds);
END

IF(@duePeriods IS NOT NULL AND LEN(@duePeriods)>0)
BEGIN
	IF(@excludePastDueModules = 0 AND EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=2)) --Today
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=3)) --Tomorrow
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=10)) --Next 7 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND  DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=11)) --Next 30 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=12)) --Next 90 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=13)) --Next 180 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=14)) --Next 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=15)) --Greater than 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;

	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblDueModuleIds);
END

SET @filteredModulesCount = (Select Count(moduleId) from #allModulesToFilter); 
--
IF @sortColumn = 0  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules   
  union  
  Select * from #tblLiveModules 
  union  
  Select * from #tblILTModules  Order By dueDate,modulePriority ASC
  
INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn ASC ;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
END  
ELSE
BEGIN
	INSERT INTO  
	 #tblAccessibleModules  	
	  Select * from #tblSPModules
	  union  
	  Select * from #tblLiveModules  
	  union  
	  Select * from #tblILTModules  
	  union  
	  Select * from #tblMoocModules 

	--Filtering out results based on filter
	DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);
	-- Sort by Due Date  
	IF @sortColumn = 1  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	END  
END

select   
moduleId,  
moduleType,  
modulePriority,  
dueDate,  
lastAccessedOn,  
enrolledOn,  
(  
 select TOP 1  
 Module_ID as moduleId,  
 Enrollment_Type as enrollmentType,  
 Audience_Metadata as audienceMeta,  
 Participation_Log as participationLog,  
 Completion_Percentage as completionPercentage,  
 Is_Complete as isCompleted,  
 Completion_Due_Date as completionDueDate,  
 Published_On as publishedDate,  
 Updated_On as updatedOn  
 from Module_Audiences where Module_Id = moduleId and User_Id = @userId  
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleAudienceJSON,  
(  
 select TOP 1  
 Module_Type as moduleType,  
 Module_LessonId as lessonId,  
 Module_ID as moduleId,  
 Module_Name as name,  
 Module_Activity_Count as activityCount,  
 Module_Metadata as metaInformation,  
 Module_Due_Date as moduleDueDate,  
 Module_State as state,  
 Skill_ID as skillId,  
 Module_Description as description,  
 Module_Auto_Publish as autoPublish,  
 Allow_Self_Enrollment as allowSelfEnrollment,
 Module_Image_URL as imageUrl  
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 mpq.Prerequesite_Module_Id as PrerequesiteModuleId,  
 mpq.Module_Id as ModuleId,
 m.Module_Name as name,
 ma.Is_Complete as isComplete
 from Module_Prerequisites mpq
 JOIN Modules m on mpq.Prerequesite_Module_Id = m.Module_ID
 LEFT JOIN Module_Audiences ma on mpq.Prerequesite_Module_Id = ma.Module_ID and ma.User_Id = @userId
 where mpq.Module_Id = moduleId
 FOR JSON PATH  
) as modulePrerequisitesJSON,  
(  
 select  
 Module_Activities_Mapping.Activity_ID as activityId,  
 cast  
 (  
 case   
 when exists (select 1 from Learner_Activity_Completion where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = @userId and Is_Complete = 1) then 1  
 else 0  
 end  
 as bit) as isConsumed,  
 Activity_Type_ID as activityType  
 from Module_Activities_Mapping inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID  
 where Module_Id = moduleId   
 FOR JSON PATH  
) as activitiesJSON,  
(  
 select TOP 1  
 Program_Id as programId,  
 Skill_Name as name  
 from Modules inner join Skills on Modules.Skill_Id = Skills.Skill_Id  
 where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleSkillJSON  
from #tblFinalResult ORDER BY Id  

SELECT * FROM #applicableFilters;
END    
GO
---- End of Script 26


Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.allowUserNameModification',CAST(1 AS BIT)) WHERE Setting_Id = 41
GO
---- End of Script 27


CREATE OR ALTER       PROCEDURE [dbo].[GetQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@searchText NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds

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

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct Participant_User_Id from Quiz_Participants
	 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
END



if @isUDFFilterToBeApplied = 1 and ( @udfFilterJson is not null or @searchText is not null)
BEGIN
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,null,null,null,null,null,null,null,null,@searchText,null

SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'


SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
 JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
 JOIN #tblFilteredUserIds on Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
where  Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
where Participant_Status = 2)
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
where Participant_Status = 2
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
qsv.ActivityId as quizId,
us.user_id as userId,
us.First_Name + us.Last_Name as fullName,
us.First_Name as firstName ,
us.Last_Name as lastName ,
us.user_name as userName,
us.User_Status as userStatus,
us.Email,
qp.Updated_On as completionDate,
qp.Timespent as timeSpent,
qsv.CorrectCount as correctQuestionCount,
qsv.UserScore as score,
qsv.UserScorePercentage as scorePercentage,
qsv.QuestionTotalScore as totalScore,
qsv.Result as status,
qsv.QuestionCount as totalQuestionCount,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
(
select count(1)+1 from Quiz_Participants_Past_Attempts
JOIN #tblQuizIds on Quiz_Participants_Past_Attempts.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_User_Id = us.user_id
) as attemptCount,'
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
+  @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
where qp.Participant_Status = 2
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'
EXEC(@Query)
END
GO
---- End of Script 28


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

---- End of Script 29


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluationResponsesByUserForEntity
	@entityId INT,
	@runEntityId INT,
	@timezoneOffsetInMins INT
AS
BEGIN

--DROP TABLE IF EXISTS #tblResponses

DECLARE @Questions NVARCHAR(MAX)
DECLARE @QuestionsAlias NVARCHAR(MAX)
DECLARE @QuestionsColumn NVARCHAR(MAX)
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query NVARCHAR(MAX)
DECLARE @evaluationId INT
DECLARE @evaluationRunId INT
DECLARE @moduleHasBatch BIT

CREATE TABLE #tblResponses
(
	User_Id INT,
	Evaluation_Run_Id INT,
	SubmittedOn DATETIME
)

SET @evaluationId = (select Evaluation_Id from Evaluations where Evaluation_Entity_Id = @entityId)
SET @evaluationRunId = (select Evaluation_Run_Id from Evaluation_Runs where Evaluation_Id = @evaluationId and Evaluation_Run_Entity_Id = @runEntityId)
SET @moduleHasBatch = 
(
	select TOP 1 cast(1 as BIT) from Evaluations
	inner join Module_Batches on Evaluations.Evaluation_Entity_Id = Module_Batches.Module_Id
	where Evaluation_Entity_Id = @entityId and Evaluation_Type = 1
)
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


SELECT @Questions= ISNULL(@Questions + ',','') 
+ QUOTENAME(Evaluation_Question_Id)
FROM (SELECT DISTINCT Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id;

SELECT @QuestionsAlias= ISNULL(@QuestionsAlias + ',','') 
+ EvaluationQuestion			
FROM (SELECT DISTINCT CONCAT(QUOTENAME(Evaluation_Question_Id),' as ',QUOTENAME(CONCAT(ROW_NUMBER() OVER (ORDER BY Evaluation_Question_Id),'. ',cast(Evaluation_Question as nvarchar(100))))) as EvaluationQuestion,Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id;

SELECT @QuestionsColumn= ISNULL(@QuestionsColumn + ',','') 
+ columnName
FROM (SELECT DISTINCT QUOTENAME(Evaluation_Question_Id) + ' NVARCHAR(MAX)' as columnName,Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id

SET @Query = 'ALTER TABLE #tblResponses ADD ' + @QuestionsColumn

EXEC(@Query)

SET @Query = 
N'
insert into #tblResponses
select
*
from
(
select 
Evaluation_Responses.Evaluator_User_Id,
Evaluation_Responses.Evaluation_Run_Id,
Question.Evaluation_Question_Id as Question,
case
when Question.Evaluation_Question_Type = 1 then convert(nvarchar,convert(DOUBLE PRECISION,Evaluation_Responses.Points))
when Question.Evaluation_Question_Type = 2 then case when Yes_Or_No = 1 then ''Yes'' else ''No'' end
when Question.Evaluation_Question_Type = 3 then 
case when ISJSON(Choice) > 0 THEN
CASE WHEN ''Others'' IN ( SELECT value FROM OPENJSON(Choice,''$''))  
	THEN
	(select STRING_AGG([value],'','') from OPENJSON(Choice)) +'' - '' + [Response_Text]
	ELSE
	(select STRING_AGG([value],'','') from OPENJSON(Choice))
	END
ELSE
	Choice
END
when Question.Evaluation_Question_Type = 4 then Response_Text
end
as UserResponse,
Evaluation_Audiences.Updated_on as SubmittedOn
from Evaluations
inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
left join Evaluation_Responses on Evaluations.Evaluation_Id = Evaluation_Responses.Evaluation_Id and Question.Evaluation_Question_Id = Evaluation_Responses.Evaluation_Question_Id
left join Evaluation_Audiences on Evaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id
AND Evaluation_Responses.Evaluator_User_Id = Evaluation_Audiences.Evaluator_User_ID

where 
Evaluation_Entity_Id = ' + cast(@entityId as VARCHAR(50)) + ' 
' + IIF(@runEntityId is not null, ' and Evaluation_Responses.Evaluation_Run_Id = ' + cast(@evaluationRunId as VARCHAR(50)) ,'') + '

)sourceTable
PIVOT
(
	MAX(UserResponse) FOR Question in (' + @Questions + ')
)pivotTable
'

EXEC(@Query)


SET @Query = 
N'
select 
User_Name as [User Id],
CONCAT(First_Name,'' '',Last_Name) as [User Name],
' + IIF(ISNULL(@moduleHasBatch,0) = 1, ' Batch_Name as [Batch Name],CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch Start Date],CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch End Date],Instructors,' ,'') + '
' + REPLACE(REPLACE(@QuestionsAlias, CHAR(10),''),CHAR(13),'') + ',
CAST(SWITCHOFFSET(SubmittedOn,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Submitted On],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as [User Status],
' + @UdfSummaryColumnName + '
from
#tblResponses
inner join Users on #tblResponses.User_Id = Users.User_Id
' + 

case when ISNULL(@moduleHasBatch,0) = 1
then
'inner join Evaluation_Runs on  #tblResponses.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id
inner join Module_Batches on Evaluation_Runs.Evaluation_Run_Entity_Id = Module_Batches.Batch_Id and Module_Batches.Module_Id = ' + cast(@entityId as VARCHAR(50)) + '
cross apply
(
	select
	STRING_AGG(First_Name + '' '' + Last_Name,'','') Instructors
	from Module_Batch_Instructors
	inner join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where Module_Id = Module_Batches.Module_Id and
	Batch_Id = Module_Batches.Batch_Id
)  as Instructors
'
else
''
end
 + '
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where (Users.Is_Archived is null or Users.Is_Archived <> 1)
ORDER BY CONCAT(First_Name,'' '',Last_Name)
'

EXEC(@Query)


END

GO
---- End of Script 30


CREATE OR ALTER     PROCEDURE [dbo].[FilterUserIds]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@journeyId INT,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null,
	@additionalFilterQuery NVARCHAR(MAX) = null
AS
BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @UdfFilterQuery AS NVARCHAR(MAX)

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

SET @Query = ''
DECLARE @managerUserStatus INT
IF @managerId is not null and @managerTypeId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) 
		+ ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Id = ' + cast(@managerId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id  and User_Managers.Manager_Type_Id = cteUserManager.Manager_Type_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerTypeId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Type_Id = ' + cast(@managerTypeId as varchar(10))  + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != cteUserManager.Manager_Id and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END



IF @udfFilterJson is NOT NULL
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SELECT @UdfFilterQuery= ISNULL(@UdfFilterQuery + ' UNION ALL ','') 
			+ filterQuery
	FROM (
		select 
		'select 
		distinct User_Id 
		from UDF_Summary 
		where '
		+
		case when fieldValue is null
		then
			'Field_Value_' + cast(fieldId as varchar(10)) + ' is null '
		else
			'Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')' 
		end
		as filterQuery from OPENJSON(@udfFilterJson)
		WITH 
		(   
			fieldId   NVARCHAR(20)   '$.fieldId',  
			fieldValue  NVARCHAR(300)  '$.fieldValue'
		)as udfFilter
		inner join Organisation_Meta_Data_Definitions on udfFilter.fieldId = Organisation_Meta_Data_Definitions.Field_ID
	) AS filters

	IF ISNULL(@UdfFilterQuery,'') <> ''
	BEGIN
		DECLARE @udfFilterCount INT = (select count(1) from OPENJSON(@udfFilterJson))
		SET @UdfFilterQuery = 'select User_Id from
								(
								' + @UdfFilterQuery + '
								)a group by User_Id having count(1) = ' + cast(@udfFilterCount as varchar(5)) 
		SET @Query = @Query + @UdfFilterQuery
	END
END

IF @userId is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'select ' + cast(@userId as varchar(10)) + ' as User_Id'
END

IF @adminUserId is not null and (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0 
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + cast(@adminUserId as varchar(10)) + ')'
END

IF @firstName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where First_Name like ''%' + @firstName + '%'''
END

IF @lastName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where Last_Name like ''%' + @lastName + '%'''
END

IF @userName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where User_Name like ''%' + @userName + '%'''
END

IF @searchText is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where ( first_name like ''%' + @searchText + '%'' 
			or last_name like ''%' + @searchText + '%'' 
			or user_name like ''%' + @searchText + '%'' 
			or email like ''%' + @searchText + '%'' ) '
END

IF @email is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where Email like ''%' + @email + '%'''
END

IF @userContexts is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + 
	N'SELECT User_Id from Users where ISJSON(User_Contexts) = 1 
	and  
	exists
	(
		select
		1
		from
		OPENJSON(User_Contexts,''$'') as userContext INNER JOIN OPENJSON(''' + @userContexts + ''',''$'') as filterUserContext  on userContext.value = filterUserContext.value
	)
	'
END


IF @userStatus is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where User_Status = ' + cast(@userStatus as varchar(1))
END

IF @additionalFilterQuery is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + @additionalFilterQuery
END


IF @Query <> ''
BEGIN
	SET @Query = REPLACE(@Query, '{insertQuery}', 'insert into #tblFilteredUserIds ');
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	select User_Id from Users
END

IF @journeyId IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id = @journeyId
	WHERE  journey_users.User_Id is null
END

IF @journeyIds IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
	WHERE  journey_users.User_Id is null
END

select #tblFilteredUserIds.User_Id from #tblFilteredUserIds
inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id
where (User_Status != 2 or ISNULL(@includeInActiveUsers,0) = 1) and (Users.Is_Archived is null or Users.Is_Archived <> 1)

END

GO

---- End of Script 31


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ======================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent summary analytics
-- ======================================================
CREATE OR ALTER PROCEDURE [dbo].[GetLearnerTimeSpentSummaryAnalytics]
(
    @udfFilterJson NVARCHAR(MAX),
    @offset INT,
    @fetchCount INT,
    @adminUserId INT,
    @firstName NVARCHAR(100),
    @lastName NVARCHAR(100),
    @userName NVARCHAR(150),
    @email NVARCHAR(150),
    @userStatus INT,
    @orderBy NVARCHAR(50),
    @orderByType NVARCHAR(50),
    @fromTimePeriod DATETIME,
    @toTimePeriod DATETIME,
    @searchText NVARCHAR(150),
    @isReport BIT,
	@includeTotalCount BIT,
    @outputColumnNames NVARCHAR(MAX) = ''
)
AS
BEGIN
    set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
    set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

    declare @totalCount bigint = 0;
    declare @udfSummaryColumn nvarchar(max);
    declare @udfSummaryColumnWithAlias nvarchar(max);
    declare @subAdminFilter nvarchar(max);

    declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max);
    declare @isGo1Available bit = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit)
    from Application_Settings
    where  Setting_Id = 33);
    declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

    declare @moduleTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_module' and Language = 'en')
    declare @artifactTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_artefact' and Language = 'en')
    declare @spTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
    declare @iltTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_classroom_module' and Language = 'en')
    declare @moocTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_mooc_module' and Language = 'en')

    declare @artifactTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @artifactTerminology + ' (mins)]', 'timeSpentArtifacts')
    declare @iltPrePostTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' Materials (mins)]', 'timeSpentILTPrePostReads')
    declare @iltTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' (mins)]', 'timeSpentILT')
    declare @spTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @spTerminology + ' (mins)]', 'timeSpentSP')
    declare @go1TimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On Go1 ' + @moduleTerminology + ' (mins)]', 'timeSpentGo1')
    declare @moocTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @moocTerminology + ' (mins)]', 'timeSpentMooc')
    declare @totalTimeSpentHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Total Time Spent (mins)]', 'totalTimeSpent')
    declare @userIdHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[User ID]', 'userId')
    declare @userNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[User Name]', 'userName')
    declare @emailHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Email]', 'email')
    declare @userStatusAlias VARCHAR(300) = iif(@isReport = 1, '[User Status]', 'userStatus')

CREATE TABLE #tblTimeSpentQueries
(
    header nvarchar(200),
    column_name nvarchar(200),
    query nvarchar(max)
)

CREATE TABLE #tblSummaryReport
(
    User_Id int,
    Time_Spent_Artifact decimal(18, 2),
    Time_Spent_ILT_PrePostReads decimal(18, 2),
    Time_Spent_ILT decimal(18, 2),
    Time_Spent_SP decimal(18, 2),
    Time_Spent_Go1 decimal(18, 2),
    Time_Spent_Mooc decimal(18, 2),
    Total_Time_Spent decimal(18, 2)
)

    -- default order by field
    SET  @orderBy = ISNULL(@orderBy,'userName')

    -- Sub Admin Filter
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
            (select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ')
    from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
        from Admin_User_Data_Access_Restrictions
        where Admin_user_id = @adminUserId
        group by admin_user_id, field_id
                  ) as tmp)
        , '');

-- udf filter
IF @udfFilterJson is not null
begin
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
                    (
                        select
            string_agg(
                                    case when fieldValue is null
                                             then
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' is null '
                                         else
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')'
                                        end,
                                    ' and '
                                )
        from OPENJSON(@udfFilterJson)
                                      WITH
                                          (
                                          fieldId   NVARCHAR(20)   '$.fieldId',
                                          fieldValue  NVARCHAR(300)  '$.fieldValue'
                                          )as udfFilter
                    )
                , '')
end

    -- first name filter
    if ISNULL(@firstName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''

    -- last name filter
    if ISNULL(@lastName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''

    -- user name filter
    if ISNULL(@userName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''

    -- email filter
    if ISNULL(@email, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''

    -- user status filter
    if ISNULL(@userStatus, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))
	
	set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' (Users.Is_Archived is null or Users.Is_Archived <> 1) '

    print(@whereQuery)

    if ISNULL(@searchText, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
        (
            Users.First_Name like ''%' + @searchText + '%''
            or Users.Last_Name like ''%' + @searchText + '%''
            or Users.User_Name like ''%' + @searchText + '%''
            or Users.Email like ''%' + @searchText + '%''
        )
        '

    IF isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1
BEGIN
        set @query = N'
            select @totalCount = count(1) 
            from Users
            inner join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery;
exec sp_executesql @query, N'@totalCount bigint out', @totalCount out
END

    if @isArtifactAvailable = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @artifactTimeSpentAlias, 'Time_Spent_Artifact', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(
                        dbo.MinOfTwo(
                            sum(Learner_Artifact_Analytics.Time_Spent), 
                            1.5 * max(Artifacts.Estimated_Duration_Seconds)
                        ) / 60.0 
                    as decimal(18,2)) as timeSpent,
                    Learner_Artifact_Analytics.User_Id
                from Learner_Artifact_Analytics
                inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
                where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                group by Artifacts.Artifact_Id, Learner_Artifact_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @iltPrePostTimeSpentAlias, 'Time_Spent_ILT_PrePostReads', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select 
                cast(
                    dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        (2 * MAX(Activities.Estimated_Duration))
                    ) / 60.0
                as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics
            inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type = 4 -- ILT
            group by Activities.Activity_Id, Learner_Activity_Analytics.User_Id
        ) tmp
        group by user_id
    ');


insert into #tblTimeSpentQueries
(header, column_name, query)
values( @iltTimeSpentAlias, 'Time_Spent_ILT', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select 
                cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent,
                Module_Audiences.User_Id
            FROM Module_Audiences
            INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
            INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
                AND Module_Batches.Batch_Id = JSON_VALUE(Audience_Metadata, ''$.batchId'')
            WHERE Modules.Module_Type = 4
            AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
            and Module_Audiences.Is_Complete = 1
            and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            group by Modules.Module_Id, Module_Audiences.User_Id
        ) as tmp
        group by user_id
    ');

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @spTimeSpentAlias, 'Time_Spent_SP', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select
                cast(dbo.MinOfTwo(
                    sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                    2 * MAX(Activities.Estimated_Duration)
                ) / 60.0 as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics
            inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
            left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type=1 -- SP
            and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
            group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
        ) as tmp
        group by user_id
    ')

    if @isGo1Available = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @go1TimeSpentAlias, 'Time_Spent_Go1', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        2 * MAX(Activities.Estimated_Duration)
                    ) / 60.0 as decimal(18,2)) timeSpent,
                    Learner_Activity_Analytics.User_Id 
                from Learner_Activity_Analytics
                inner join Module_Activities_Mapping on Learner_Activity_Analytics.Activity_ID = Module_Activities_Mapping.Activity_Id
                inner join Activities ON Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
                inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
                inner join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                and Modules.Module_Type=1 -- SP
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
                group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values(@moocTimeSpentAlias, 'Time_Spent_Mooc', N'
        select
            cast(sum(
                case when Module_Audiences.Cumulative_Time_Spent > 0 then
                    dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
                else 
                    (Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
                end
            )
            as decimal(18,2)) timeSpent,
            Module_Audiences.User_Id
        from Module_Audiences
        inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
        where Modules.Module_Type=3 -- MOOC
        and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
        group by Module_Audiences.User_Id
    ');

SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

    if (not exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy) and @orderBy != @totalTimeSpentHeaderAlias) or isnull(@isReport, 0) = 1
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select user_id from (
                select 
                    Users.User_Id,
                    Users.User_Name ' + @userIdHeaderAlias + ',
                    Users.First_Name + '' '' + Users.Last_Name ' + @userNameHeaderAlias + ',
                    Users.Email ' + @emailHeaderAlias + ',
                    case
                        when Users.User_Status = 1 then
                            ''Active''
                        when Users.User_Status = 2 then
                            ''Inactive''
                        when Users.User_Status = 3 then
                            ''Locked''
                        when Users.User_Status = 4 then
                            ''Guest''
                        else ''Unknown''
                    end as ' + @userStatusAlias + '
                    ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
                from users 
                left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
                ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                         ' ) tmp ' +
                         iif(@isReport = 1, ' order by [User Name] ',
                             iif(@orderBy = @totalTimeSpentHeaderAlias, '', 'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
                 OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
                 FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                                 )
                             )
        exec(@query)
end

    if @orderBy = @totalTimeSpentHeaderAlias
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select users.user_id 
            from users 
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery
        exec(@query)
end

    if isnull(@isReport, 0) <> 1 and exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy)
begin
        set @query = N'
            insert into #tblSummaryReport (user_id, ' + (select column_name
        from #tblTimeSpentQueries
        where header = @orderBy) + ') 
            select users.user_id,  tmp.timeSpent
            from users 
            left join (
                ' + (select query
        from #tblTimeSpentQueries
        where header = @orderBy) + '
            ) tmp on tmp.user_id = users.user_id
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                         'order by tmp.timeSpent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
        exec(@query)
end


    declare @timeSpentQuery nvarchar(max)
    declare @column nvarchar(200) = (select column_name
    from #tblTimeSpentQueries
    where header = @orderBy)

    --loop through other columns and then update the column values
    declare query_cursor cursor for
select column_name, query
from #tblTimeSpentQueries
where header != @orderBy

    open query_cursor

    fetch next from query_cursor into @column, @timeSpentQuery

    while @@FETCH_STATUS = 0
begin
        set @query = N'
            update t1
                set t1.' + @column + ' = t2.timeSpent
            from #tblSummaryReport t1 
            inner join (
            ' + @timeSpentQuery + '
            ) as t2 on t1.user_id = t2.user_id'

        exec(@query)

        fetch next from query_cursor into @column, @timeSpentQuery
end

update #tblSummaryReport
set Total_Time_Spent = ISNULL(Time_Spent_Artifact, 0)
    + ISNULL(Time_Spent_Go1, 0)
    + ISNULL(Time_Spent_ILT, 0)
    + ISNULL(Time_Spent_ILT_PrePostReads, 0)
    + ISNULL(Time_Spent_Mooc, 0)
    + ISNULL(Time_Spent_SP, 0)

    set @query = N'
        select 
            ' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
            Users.User_Name ' + @userIdHeaderAlias + ',
            Users.First_Name + '' '' + Users.Last_Name ' + @userNameHeaderAlias + ',
            Users.Email ' + @emailHeaderAlias + ',
            case
                when Users.User_Status = 1 then
                    ''Active''
                when Users.User_Status = 2 then
                    ''Inactive''
                when Users.User_Status = 3 then
                    ''Locked''
                when Users.User_Status = 4 then
                    ''Guest''
                else ''Unknown''
            end as ' + @userStatusAlias + ',
            ' + iif(@isArtifactAvailable = 1, '#tblSummaryReport.Time_Spent_Artifact ' + @artifactTimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_ILT_PrePostReads ' + @iltPrePostTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_ILT ' + @iltTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_SP ' + @spTimeSpentAlias + ',
             ' + iif(@isGo1Available = 1, '#tblSummaryReport.Time_Spent_Go1 ' + @go1TimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_Mooc ' + @moocTimeSpentAlias + ',
            #tblSummaryReport.Total_Time_Spent ' + @totalTimeSpentHeaderAlias + '
            ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
        from Users
        inner join #tblSummaryReport on #tblSummaryReport.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id'
        + iif(@orderBy = @totalTimeSpentHeaderAlias,
              ' order by #tblSummaryReport.Total_Time_Spent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                     , iif(@isReport = 1, ' order by [User Name] ', ''))

SET @query = IIF(ISNULL(@outputColumnNames, '') <> '' , ' select ' + @outputColumnNames +' from ('+ @query +') as U ', @query)
    exec(@query)
END
GO

---- End of Script 32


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
	@totalUserCount INT = 0 OUTPUT
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds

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
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,0 as Attempt_Number from Quiz_Participants
	UNION
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,Attempt_Number from Quiz_Participants_Past_Attempts
) as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID and qsv.AttemptNumber = qp.Attempt_Number
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
where qp.Participant_Status = 2 order by us.user_name,attemptCount
'
EXEC(@Query)
END

GO
---- End of Script 33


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

---- End of Script 34
