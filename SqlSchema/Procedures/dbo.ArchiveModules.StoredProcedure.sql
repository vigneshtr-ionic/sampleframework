SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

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
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On,Archived_On, Timespent, Meta_Data )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, @now, Timespent, Meta_Data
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
			INSERT INTO Quiz_Question_Objects_Archive (Quiz_Id,Question_No,Question_Type,Difficulty_Level,Question_Ser_String,Updated_On,Section_Name,Answer_Explanation,Archived_On,Section_Id)
			SELECT Quiz_Id,Question_No,Question_Type,Difficulty_Level,Question_Ser_String,Updated_On,Section_Name,Answer_Explanation, @now, Section_Id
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
