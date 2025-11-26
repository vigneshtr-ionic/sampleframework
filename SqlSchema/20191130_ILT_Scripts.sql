-- External Training points
IF (Select JSON_VALUE(Setting_Value,'$.pointsTable.externalClassroomModuleCompletion') from Application_Settings where Setting_Id = 18 ) IS NULL
BEGIN
Update Application_Settings set Setting_Value =  JSON_MODIFY(Setting_Value,'$.pointsTable.externalClassroomModuleCompletion',0) where Setting_Id = 18
END
GO

-- Createdby and Created on in Module_Batches
IF COL_LENGTH('Module_Batches', 'Created_By') IS NULL
BEGIN
   Alter Table Module_Batches  Add Created_By INT
END
GO

IF COL_LENGTH('Module_Batches', 'Created_On') IS NULL
BEGIN
   Alter Table Module_Batches  Add Created_On DATETIME
END
GO

-- Created on and created by in Module batches deleted
IF COL_LENGTH('Module_Batches_Deleted', 'Created_By') IS NULL
BEGIN
   Alter Table Module_Batches_Deleted  Add Created_By INT
END
GO

IF COL_LENGTH('Module_Batches_Deleted', 'Created_On') IS NULL
BEGIN
   Alter Table Module_Batches_Deleted  Add Created_On DATETIME
END
GO

-- Updating Module_Author for old batches
Update Module_Batches set Created_By = (Select top 1 Module_Author from Modules where Module_id = Module_Batches.Module_Id),Created_On = Updated_On where Created_by IS NULL
GO

-- New Template for Cancel
IF NOT EXISTS (Select 1 from Constants_Email_Types where Email_Type_Id = 54)
BEGIN
INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image], [Configuration_MetaData]) VALUES (54, N'Notify {term_learner_1} when a ILT batch marked as cancelled', N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html', N'learnerFirstName,learnerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue', N'{{classroomModuleName}} - Batch Cancelled', N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />The batch in classroom module: {{classroomModuleName}} where you were enrolled as confirmed/waitlisted participant has been cancelled.<br /><br/><br/><b>Description:</b> {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}. <br/><br/>We apologise for the inconvenience.', N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png', N'{"category":"{term_classroom_module_1}","categoryOrder":3}')
END
GO

-- New Template for Cancel
IF NOT EXISTS (Select 1 from Constants_Email_Types where Email_Type_Id = 55)
BEGIN
INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image], [Configuration_MetaData]) VALUES (55, N'Notify trainer when an ILT batch cancelled', N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html', N'trainerFirstName,trainerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue', N'{{classroomModuleName}} - Batch cancelled', N'Hi {{trainerFirstName}} {{trainerLastName}}<br /><br />The batch in classroom module: {{classroomModuleName}} in which you are an instructor has been removed.<br /><br/><br/><b>Description:</b> {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}. <br/><br/>We apologise for the inconvenience.', N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png', N'{"category":"{term_classroom_module_1}","categoryOrder":3}')
END
GO


-- External training enable/disable
Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled',CAST(0 AS BIT)) where Setting_Id = 44
GO

-- Delete user to handle batch author
/****** Object:  StoredProcedure [dbo].[DeleteUsers]    Script Date: 28-11-2019 12:30:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

  
ALTER   PROCEDURE [dbo].[DeleteUsers]    
 @userIds NVARCHAR(max),    
 @isK12 INT    
AS    
    
BEGIN    
    
BEGIN TRY    
 BEGIN TRANSACTION    
  DECLARE @adminUserId INT    
  DECLARE @tblUserIds TABLE (UserId INT)    
  INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')    
  SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%' OR User_Contexts LIKE '%7%'))    
    
  DECLARE @whereConditionForUser_Id NVARCHAR(MAX)    
  SET @whereConditionForUser_Id = 'WHERE User_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForParticipant_Id NVARCHAR(MAX)    
  SET @whereConditionForParticipant_Id = 'WHERE Participant_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForStudent_Parent_Mapping NVARCHAR(MAX)    
  SET @whereConditionForStudent_Parent_Mapping = 'WHERE Student_User_Id IN (' + @userIds + ') OR Parent_User_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForStudent_User_Id NVARCHAR(MAX)    
  SET @whereConditionForStudent_User_Id = 'WHERE Student_User_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForJourney_Id NVARCHAR(MAX)    
  SET @whereConditionForJourney_Id = 'WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (' + @userIds + '))'    
    
  DECLARE @whereConditionForCreated_By NVARCHAR(MAX)    
  SET @whereConditionForCreated_By = 'WHERE Created_By IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForMember_Id NVARCHAR(MAX)    
  SET @whereConditionForMember_Id = 'WHERE Member_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForAdmin_User_Id NVARCHAR(MAX)    
  SET @whereConditionForAdmin_User_Id = 'WHERE Admin_User_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForUser_IdOrManager_Id NVARCHAR(MAX)    
  SET @whereConditionForUser_IdOrManager_Id = 'WHERE User_Id IN (' + @userIds + ') OR Manager_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForParticipant_User_Id NVARCHAR(MAX)    
  SET @whereConditionForParticipant_User_Id = 'WHERE Participant_User_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForDownloaded_By NVARCHAR(MAX)    
  SET @whereConditionForDownloaded_By = 'WHERE Downloaded_By IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForView_Id NVARCHAR(MAX)    
  SET @whereConditionForView_Id = 'WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (' + @userIds + '))'    
    
  DECLARE @whereConditionForAttachment_Id NVARCHAR(MAX)    
  SET @whereConditionForAttachment_Id = 'WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (' + @userIds + '))'    
    
  DECLARE @whereConditionForUploaded_By NVARCHAR(MAX)    
  SET @whereConditionForUploaded_By = 'WHERE Uploaded_By IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForModuleBatchInstructor NVARCHAR(MAX)  
  SET @whereConditionForModuleBatchInstructor = 'WHERE Instructor_User_Id IN (' + @userIds + ')'  
  
    
  UPDATE Programs SET Program_Created_By = @adminUserId WHERE Program_Created_By IN (SELECT UserId FROM @tblUserIds)    
  UPDATE Modules SET Module_Author = @adminUserId WHERE Module_Author IN (SELECT UserId FROM @tblUserIds)  
  UPDATE Module_Batches SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)
  UPDATE Skills SET Skill_Created_By = @adminUserId WHERE Skill_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
    IF @isK12 = 1    
    BEGIN    
      -- check if user has created courses and transfer ownership    
      UPDATE Courses SET Course_Created_By = @adminUserId WHERE Course_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      -- check if user has created batches and transfer ownership    
      UPDATE Batches SET Batch_Created_By = @adminUserId WHERE Batch_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      UPDATE Lesson_Topics SET Topic_Created_By = @adminUserId WHERE Topic_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      UPDATE Lessons SET Lesson_Created_By = @adminUserId WHERE Lesson_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      EXEC InsertToDeletedTable 'Batches_User_Mapping',@whereConditionForUser_Id;    
      DELETE FROM Batches_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Course_User_Mapping',@whereConditionForUser_Id;    
      DELETE FROM Course_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Learner_Class_Participation',@whereConditionForParticipant_Id;    
      DELETE FROM Learner_Class_Participation WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Student_Parent_Mapping',@whereConditionForStudent_Parent_Mapping;    
      DELETE FROM Student_Parent_Mapping WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds) OR Parent_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'GradeBook_Custom_Component_Student_Scores',@whereConditionForStudent_User_Id;    
      DELETE FROM GradeBook_Custom_Component_Student_Scores  WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds);    
    END    
    ELSE    
    BEGIN    
      UPDATE Teams SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      EXEC InsertToDeletedTable 'Learner_Module_Summary',@whereConditionForUser_Id;    
      DELETE FROM Learner_Module_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);     
    
      EXEC InsertToDeletedTable 'Learner_Skill_Analytics',@whereConditionForUser_Id;    
      DELETE FROM Learner_Skill_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForUser_Id;    
      DELETE FROM Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
  
   EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForUser_Id;    
      DELETE FROM User_Certificates WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
    
      EXEC InsertToDeletedTable 'Module_Batch_Instructors', @whereConditionForModuleBatchInstructor;  
      DELETE FROM Module_Batch_Instructors WHERE Instructor_User_Id IN (SELECT UserId FROM @tblUserIds);  
  
      EXEC InsertToDeletedTable 'Participant_Activity_Engagement_Analytics',@whereConditionForParticipant_Id;    
      DELETE FROM Participant_Activity_Engagement_Analytics WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Skill_Users_Mapping',@whereConditionForUser_Id;    
      DELETE FROM Skill_Users_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Journey_User_Module_Sequencing',@whereConditionForJourney_Id;    
      DELETE FROM Journey_User_Module_Sequencing WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));    
    
      EXEC InsertToDeletedTable 'Journey_Modules',@whereConditionForJourney_Id;    
      DELETE FROM Journey_Modules WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));    
    
      EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForJourney_Id;    
      DELETE FROM Journey_Users WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));    
    
      EXEC InsertToDeletedTable 'Learner_Journeys',@whereConditionForCreated_By;    
      DELETE FROM Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Team_Members',@whereConditionForMember_Id;    
      DELETE FROM Team_Members WHERE Member_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'User_Managers',@whereConditionForUser_IdOrManager_Id;    
      DELETE FROM User_Managers WHERE User_Id IN (SELECT UserId FROM @tblUserIds) OR Manager_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereConditionForAdmin_User_Id;   
      DELETE FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id IN (SELECT UserId FROM @tblUserIds);    
    END    
    
    UPDATE Quizzes SET Quiz_Author = @adminUserId WHERE Quiz_Author IN (SELECT UserId FROM @tblUserIds)    
    UPDATE Assignments SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)    
    
    EXEC InsertToDeletedTable 'Feedback_Responses',@whereConditionForUser_Id;    
    DELETE FROM Feedback_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Leaderboard_Log',@whereConditionForUser_Id;    
    DELETE FROM Leaderboard_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Leaderboard',@whereConditionForUser_Id;    
    DELETE FROM Leaderboard WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Document_Activity_Details',@whereConditionForCreated_By;    
    DELETE FROM Document_Activity_Details WHERE Created_By IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Learner_Activity_Analytics',@whereConditionForUser_Id;    
    DELETE FROM Learner_Activity_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Learner_Activity_Completion',@whereConditionForUser_Id;    
    DELETE FROM Learner_Activity_Completion WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Activity_View_Log',@whereConditionForUser_Id;    
    DELETE FROM Activity_View_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Quiz_Participant_Answers',@whereConditionForParticipant_User_Id;    
    DELETE FROM Quiz_Participant_Answers WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Quiz_Participants',@whereConditionForParticipant_User_Id;    
    DELETE FROM Quiz_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Device_Notification_Register',@whereConditionForUser_Id;    
    DELETE FROM User_Device_Notification_Register WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Content_Download_Log',@whereConditionForDownloaded_By;    
    DELETE FROM User_Content_Download_Log WHERE Downloaded_By IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Meta_Data',@whereConditionForUser_Id;    
    DELETE FROM User_Meta_Data WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Preference',@whereConditionForUser_Id;    
    DELETE FROM User_Preference WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Sessions',@whereConditionForUser_Id;    
    DELETE FROM User_Sessions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Product_Permissions',@whereConditionForUser_Id;    
    DELETE FROM User_Product_Permissions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Notifications',@whereConditionForUser_Id;    
    DELETE FROM Notifications WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'BuzzPost_Comments',@whereConditionForView_Id;    
    DELETE FROM BuzzPost_Comments WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds));    
    
    EXEC InsertToDeletedTable 'BuzzPost_Views',@whereConditionForUser_Id;    
    DELETE FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'BuzzPost_Audience',@whereConditionForUser_Id;    
    DELETE FROM BuzzPost_Audience WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Assignment_Participants',@whereConditionForParticipant_User_Id;    
    DELETE FROM Assignment_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForUser_Id;    
    DELETE FROM Question_User_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForAttachment_Id;    
    DELETE FROM File_Attachment_Pages WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds));    
    
    EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForUploaded_By;    
    DELETE FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds);     
    
    EXEC InsertToDeletedTable 'Users',@whereConditionForUser_Id;    
    DELETE FROM Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
 COMMIT TRANSACTION    
END TRY    
BEGIN CATCH    
 IF(@@TRANCOUNT > 0)    
  ROLLBACK TRANSACTION;    
 THROW    
END CATCH    
    
END    
    
-- Filter Enrollable classroom 

/****** Object:  StoredProcedure [dbo].[FilterEnrollableClassRoomModules]    Script Date: 28-11-2019 17:55:08 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER   PROCEDURE [dbo].[FilterEnrollableClassRoomModules]
	@moduleIds NVARCHAR(MAX)
AS
BEGIN

CREATE TABLE #tblModuleIds
(
	moduleId INT
);


CREATE TABLE #tblFilteredModulesIds
(
	moduleId INT
);

CREATE TABLE #tblModuleBatches
(
	moduleId INT,
	batchId INT,
	batchMeta NVARCHAR(MAX),
	registrationClosingDate DATETIME,
	allowedEnrollmentType INT,
	allowWaitList BIT,
	capacity INT,
	waitlistCapacity INT,
	isNominationBatch BIT,
	batchEndDate DATETIME
);

INSERT INTO #tblModuleIds 
   SELECT Item FROM UTIL_SplitString(@moduleIds,',');


INSERT INTO #tblModuleBatches
	Select Module_Id as moduleId,
	Batch_Id as batchId,
	Batch_MetaData as batchMeta,
	CASE
	WHEN JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') IS NOT NULL AND JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') != ''
	THEN
	JSON_VALUE(Batch_MetaData,'$.registrationClosingDate')
	ELSE NULL END as registrationClosingDate,
	JSON_VALUE(Batch_MetaData,'$.allowedEnrollmentType') as allowedEnrollmentType,
	CAST(JSON_VALUE(Batch_MetaData,'$.allowWaitList') AS BIT) as allowWaitList,
	JSON_VALUE(Batch_MetaData,'$.capacity') AS capacity,
	JSON_VALUE(Batch_MetaData,'$.waitlistCapacity') AS waitlistCapacity,
	CAST(JSON_VALUE(Batch_MetaData,'$.isNominationBatch') AS BIT) AS isNominationBatch,
	Batch_End_Date as batchEndDate
	from Module_Batches where Module_Id IN (Select * from #tblModuleIds)
	AND Batch_Status != 3
	AND Batch_MetaData IS NOT NULL 
	AND LEN(Batch_MetaData) > 0 
	AND ISJSON(Batch_MetaData) > 0

INSERT INTO #tblFilteredModulesIds 
  Select moduleId from #tblModuleBatches
  where 
  (
		-- Nomination Batches--
	  (
		 isNominationBatch = 1
		 AND 
		 (
			  (
				  registrationClosingDate IS NULL 
				  OR registrationClosingDate = ''
			  )
			  OR
			  (
				  registrationClosingDate IS NOT NULL 
				  AND registrationClosingDate != '' AND
				  registrationClosingDate > GETUTCDATE()
			  )
		  )
		  AND
		  (
				(waitlistCapacity IS NULL OR waitlistCapacity = 0 )
				OR 
				waitlistCapacity > 
				(
					Select count(*) from Classroom_Module_Users 
					where batch_id = batchId AND Batch_user_status = 2
				)
		  )
	  )
	  OR
	  -- Normal Batches --
	  (
		  (
			  (
				  registrationClosingDate IS NULL 
				  OR registrationClosingDate = ''
			  )
			  OR
			  (
				  registrationClosingDate IS NOT NULL 
				  AND registrationClosingDate != '' AND
				  registrationClosingDate > GETUTCDATE()
			  )
		  )
		  AND 
		  (
				(
					batchEndDate IS NULL
				)
				OR
				(
				  batchEndDate IS NOT NULL AND batchEndDate > GETUTCDATE()
				)
		  )
		  AND 
		  (
			 (
				  allowedEnrollmentType = 0
				  AND
				  (
					allowWaitList = 1
					AND 
					(
						(
							capacity = 0 
							OR 
							capacity > 
								(
									Select count(*) from Classroom_Module_Users 
									where batch_id = batchId AND Batch_user_status = 1
								)
						)
						OR
						(
							waitlistCapacity = 0 
							OR 
							waitlistCapacity > 
								(
									Select count(*) from Classroom_Module_Users 
									where batch_id = batchId AND Batch_user_status = 2
								)
						)
					)
				  )	
				  OR
				  (
					allowWaitList = 0
					AND 
					(
						capacity = 0 
						OR 
						capacity > 
							(
								Select count(*) from Classroom_Module_Users 
								where batch_id = batchId AND Batch_user_status = 1
							)
					)
				  )
			)
			OR
			(
					allowedEnrollmentType = 1
					AND
					(
						waitlistCapacity = 0 
						OR 
						waitlistCapacity > 
						(
							Select count(*) from Classroom_Module_Users 
							where batch_id = batchId AND Batch_user_status = 2
						)
					)
			)
	  )
	)
)

Select Distinct moduleId from #tblFilteredModulesIds;

END

-- ToDo take only published ILTs
/****** Object:  StoredProcedure [dbo].[GetAccessiblePendingModuleIds]    Script Date: 28-11-2019 18:00:30 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER     PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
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
@timeZoneOffset INT =0
AS  
  
BEGIN  
  
--DECLARE @userId INT = 17;  
--DECLARE  @sortColumn INT = 0  
--DECLARE @sortType BIT = 0  
--DECLARE @rowCount INT = 20  
--DECLARE @offSet INT = 0  
--DECLARE @totalModuleCount INT  = 0  
  
--IF OBJECT_ID('tempdb..#tblSPModules') IS NOT NULL  
--    DROP TABLE #tblSPModules  
--IF OBJECT_ID('tempdb..#tblLiveModules') IS NOT NULL  
--    DROP TABLE #tblLiveModules  
--IF OBJECT_ID('tempdb..#tblILTModules') IS NOT NULL  
--    DROP TABLE #tblILTModules  
--IF OBJECT_ID('tempdb..#tblMoocModules') IS NOT NULL  
--    DROP TABLE #tblMoocModules  
--IF OBJECT_ID('tempdb..#tblAccessibleModules') IS NOT NULL  
--DROP TABLE #tblAccessibleModules  
--IF OBJECT_ID('tempdb..#tblDefaultSorted') IS NOT NULL  
--DROP TABLE #tblDefaultSorted  
--IF OBJECT_ID('tempdb..#tblFinalResult') IS NOT NULL  
--DROP TABLE #tblFinalResult  
  
  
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
  
  
  
Insert Into #tblSPModules  
  
Select ma.Module_Id,  
    m.Module_Type as moduleType,  
 3 as modulePriority,  
 ma.Completion_Due_Date AS dueDate,  
 CASE WHEN   
 EXISTS  
 (Select top 1 la.Start_Time from Learner_Activity_Analytics la  
 join Module_Activities_Mapping mam on la.Activity_Id = mam.Activity_ID  
 where mam.module_id = ma.Module_id AND la.User_Id = ma.User_Id)  
 THEN  
 (Select top 1 la.Start_Time from Learner_Activity_Analytics la  
 join Module_Activities_Mapping mam on la.Activity_Id = mam.Activity_ID  
 where mam.module_id = ma.Module_id  AND la.User_Id = ma.User_Id order by la.Start_Time DESC)  
 ELSE  
 ma.Updated_On  
 END   
 AS lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from Module_Audiences AS ma  
 join Modules AS m on ma.Module_Id = m.Module_Id  
 where m.Module_State IN (2,4) AND   
 ma.Is_Complete = 0 AND  
 m.Module_Type = 1 AND ma.User_Id = @userId AND    
 (  
 m.Module_Metadata IS NULL OR m.Module_Metadata = '' OR  
 ISJSON(m.Module_Metadata) = 0   
 OR   
      
    (  
    (m.Module_Metadata IS NOT NULL AND m.Module_Metadata <> '' AND LEN(m.Module_Metadata) > 0)   
    AND   
    (  
    (  
    CAST(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') AS BIT) = 1 AND   
    (   
     (CAST(JSON_VALUE(m.Module_Metadata,'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE())  
      OR   
      m.Module_Due_Date >= GETUTCDATE()  
    )  
     
  )  
  OR  
    (
		JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') IS NULL 
		OR
		CAST(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') AS BIT) = 0
	)  
  )  
  )  
 )  
  
Insert Into #tblLiveModules  
  
Select ma.Module_Id,  
 m.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (m.Module_Metadata IS NOT NULL AND LEN(m.Module_Metadata) > 0) AND  
  ISJSON(m.Module_Metadata) > 0 AND   
  (JSON_VALUE(m.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(m.Module_Metadata,'$.scheduledDate') IS NOT NULL)  
 )  
 THEN  
 TRY_PARSE(JSON_VALUE(m.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from Module_Audiences AS ma  
 join Modules AS m on ma.Module_Id = m.Module_Id  
 where m.Module_Type = 2 AND ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 m.Module_Metadata IS NULL OR m.Module_Metadata = '' OR  
 ISJSON(m.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(m.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(m.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1)  
  OR  
    (  
    ((m.Module_Metadata IS NOT NULL AND m.Module_Metadata <> ''  
    AND LEN(m.Module_Metadata) > 0)   
    AND ISJSON(m.Module_Metadata) > 0)  
    AND TRY_PARSE(JSON_VALUE(m.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND m.Module_State = 1  
    )  
   ))  
  
  
Insert Into #tblMoocModules  
  
Select ma.Module_Id,  
    m.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate,  
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from Module_Audiences AS ma  
 join Modules AS m on ma.Module_Id = m.Module_Id  
 where m.Module_Type = 3 AND   
 ma.Is_Complete = 0 AND ma.User_Id = @userId  
  
  
Insert Into #tblILTModules  
  
 Select cmu.Module_Id,  
     m.Module_Type as moduleType,  
     1 as modulePriority,  
        mb.Batch_Start_Date as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn  
 from Classroom_Module_Users AS cmu  
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id  
  join Modules AS m on ma.Module_Id = m.Module_Id  
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id  
  where m.Module_State IN (2,4,3) AND  
  ma.Is_Complete = 0 AND  
     ma.User_Id = @userId AND  
     (  
	 -- Published
    (cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR  
      (  
       cmu.isSurveyAvailable = 1 AND   
       cmu.isSurveyAttended = 0 AND  
       cmu.Attendance_status = 'present'  
      )  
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
IF(@tmpCount>0)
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
IF(@tmpCount>0)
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
	VALUES('Last 180 days','enrolledDate',7,@tmpCount);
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
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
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
 Module_Image_URL as imageUrl  
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 Prerequesite_Module_Id as PrerequesiteModuleId,  
 Module_Id as ModuleId  
 from Module_Prerequisites where Module_Id = moduleId   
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
  


-- New Permission for Add batch

SET IDENTITY_INSERT Constants_Role_Permissions ON                                  
GO

IF NOT EXISTS (Select top 1 * from Constants_Role_Permissions where User_Role_Permission_Id = 32)
BEGIN
INSERT INTO [dbo].[Constants_Role_Permissions]
           ([User_Role_Permission_Id]
		   ,[User_Role_Permission_Name]
           ,[User_Role_Permission_Segment]
           ,[User_Role_Permission_Level]
           ,[User_Role_Permission_Context_Id])
     VALUES
           (32
		   ,'Add Batches under {term_classroom_module_n} '
           ,'Corporate'
           ,'Skill'
           ,1)
END
GO

SET IDENTITY_INSERT Constants_Role_Permissions OFF
GO

-- Update Batch status as 2 if Module is Published 

Update Module_Batches set Batch_Status = 2 where Module_Id in (Select Module_id from Modules where Module_State = 2 OR Module_State = 3) AND Batch_Status = 1
Go


-- Module Accessibility view Added Add batch permission for ILT

/****** Object:  View [dbo].[Skill_Master_Modules_Accessibility_View]    Script Date: 04-12-2019 13:21:50 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


ALTER   VIEW [dbo].[Skill_Master_Modules_Accessibility_View] AS
--SELF PACED
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)

-- view/add/publish self paced
and M.Module_Type = 1
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID 
				and (UR.User_Role_Permission_Id = 27 OR UR.User_Role_Permission_Id = 31) 
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID 
				and (UR.User_Role_Permission_Id = 27 OR UR.User_Role_Permission_Id = 31) 
		)
		and exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 2
		)
		and ( M.Module_Author = U.User_Id or not exists 
			(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
	)
)

union

-- MOOC
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)

-- view/add mooc
and M.Module_Type = 3
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 28
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 28
		)
		and exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 16
		)
		and ( M.Module_Author = U.User_Id or not exists 
			(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
	)
)

union

-- LIVE
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)
-- view/add live
and M.Module_Type = 2
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 29
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 29
		)
		and 
		( 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 13
				)
				and ( M.Module_Author = U.User_Id or not exists 
					(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 14
				)
				and (
					exists (select 1 from Module_Trainers_View 
						Where Trainer_Type = 'presenter' and Trainer_Id = U.User_Id and M.Module_ID = Module_Id)
				)
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 15
				)
				and (
					exists (select 1 from Module_Trainers_View 
						Where Trainer_Type = 'moderator' and Trainer_Id = U.User_Id and M.Module_ID = Module_Id)
				)
			)
		)
	)
)

union

-- CLASSROOM
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)

-- view/add classroom
and M.Module_Type = 4
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and (UR.User_Role_Permission_Id = 30 OR UR.User_Role_Permission_Id = 32)
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 30
		)
		and 
		( 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 25
				)
				and ( M.Module_Author = U.User_Id or not exists 
					(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 26
				)
				and (
					exists (select 1 from Module_Batch_Instructors 
						Where Instructor_User_Id = U.User_Id and Module_Id = M.Module_ID)
				)
			)
		)
	)
)
GO


-- Update Leaderboard Rule book with External ILT 
IF NOT EXISTS (Select 1 from Application_Settings where Setting_Id = 18 AND JSON_Query(Setting_Value,'$.pointsTableDefinitions') LIKE '%eventName":"externalClassroomModuleCompletion%')
BEGIN
Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value, 'append $.pointsTableDefinitions', JSON_QUERY(N'{"eventName":"externalClassroomModuleCompletion","description":"Points awarded to {term_learner_n} for attending an External {term_classroom_module_1}","category":"Learning"}')) where Setting_Id = 18
END
GO


-- Alter GetAccessiblePendingModuleIds to get the selfenrollment setting value

/****** Object:  StoredProcedure [dbo].[GetAccessiblePendingModuleIds]    Script Date: 09-12-2019 12:29:49 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER     PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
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
@timeZoneOffset INT =0
AS  
  
BEGIN  
  
--DECLARE @userId INT = 17;  
--DECLARE  @sortColumn INT = 0  
--DECLARE @sortType BIT = 0  
--DECLARE @rowCount INT = 20  
--DECLARE @offSet INT = 0  
--DECLARE @totalModuleCount INT  = 0  
  
--IF OBJECT_ID('tempdb..#tblSPModules') IS NOT NULL  
--    DROP TABLE #tblSPModules  
--IF OBJECT_ID('tempdb..#tblLiveModules') IS NOT NULL  
--    DROP TABLE #tblLiveModules  
--IF OBJECT_ID('tempdb..#tblILTModules') IS NOT NULL  
--    DROP TABLE #tblILTModules  
--IF OBJECT_ID('tempdb..#tblMoocModules') IS NOT NULL  
--    DROP TABLE #tblMoocModules  
--IF OBJECT_ID('tempdb..#tblAccessibleModules') IS NOT NULL  
--DROP TABLE #tblAccessibleModules  
--IF OBJECT_ID('tempdb..#tblDefaultSorted') IS NOT NULL  
--DROP TABLE #tblDefaultSorted  
--IF OBJECT_ID('tempdb..#tblFinalResult') IS NOT NULL  
--DROP TABLE #tblFinalResult  
  
  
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
  
  
  
Insert Into #tblSPModules  
  
Select ma.Module_Id,  
    m.Module_Type as moduleType,  
 3 as modulePriority,  
 ma.Completion_Due_Date AS dueDate,  
 CASE WHEN   
 EXISTS  
 (Select top 1 la.Start_Time from Learner_Activity_Analytics la  
 join Module_Activities_Mapping mam on la.Activity_Id = mam.Activity_ID  
 where mam.module_id = ma.Module_id AND la.User_Id = ma.User_Id)  
 THEN  
 (Select top 1 la.Start_Time from Learner_Activity_Analytics la  
 join Module_Activities_Mapping mam on la.Activity_Id = mam.Activity_ID  
 where mam.module_id = ma.Module_id  AND la.User_Id = ma.User_Id order by la.Start_Time DESC)  
 ELSE  
 ma.Updated_On  
 END   
 AS lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from Module_Audiences AS ma  
 join Modules AS m on ma.Module_Id = m.Module_Id  
 where m.Module_State IN (2,4) AND   
 ma.Is_Complete = 0 AND  
 m.Module_Type = 1 AND ma.User_Id = @userId AND    
 (  
 m.Module_Metadata IS NULL OR m.Module_Metadata = '' OR  
 ISJSON(m.Module_Metadata) = 0   
 OR   
      
    (  
    (m.Module_Metadata IS NOT NULL AND m.Module_Metadata <> '' AND LEN(m.Module_Metadata) > 0)   
    AND   
    (  
    (  
    CAST(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') AS BIT) = 1 AND   
    (   
     (CAST(JSON_VALUE(m.Module_Metadata,'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE())  
      OR   
      m.Module_Due_Date >= GETUTCDATE()  
    )  
     
  )  
  OR  
    (
		JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') IS NULL 
		OR
		CAST(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') AS BIT) = 0
	)  
  )  
  )  
 )  
  
Insert Into #tblLiveModules  
  
Select ma.Module_Id,  
 m.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (m.Module_Metadata IS NOT NULL AND LEN(m.Module_Metadata) > 0) AND  
  ISJSON(m.Module_Metadata) > 0 AND   
  (JSON_VALUE(m.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(m.Module_Metadata,'$.scheduledDate') IS NOT NULL)  
 )  
 THEN  
 TRY_PARSE(JSON_VALUE(m.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from Module_Audiences AS ma  
 join Modules AS m on ma.Module_Id = m.Module_Id  
 where m.Module_Type = 2 AND ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 m.Module_Metadata IS NULL OR m.Module_Metadata = '' OR  
 ISJSON(m.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(m.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(m.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1)  
  OR  
    (  
    ((m.Module_Metadata IS NOT NULL AND m.Module_Metadata <> ''  
    AND LEN(m.Module_Metadata) > 0)   
    AND ISJSON(m.Module_Metadata) > 0)  
    AND TRY_PARSE(JSON_VALUE(m.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND m.Module_State = 1  
    )  
   ))  
  
  
Insert Into #tblMoocModules  
  
Select ma.Module_Id,  
    m.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate,  
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from Module_Audiences AS ma  
 join Modules AS m on ma.Module_Id = m.Module_Id  
 where m.Module_Type = 3 AND   
 ma.Is_Complete = 0 AND ma.User_Id = @userId  
  
  
Insert Into #tblILTModules  
  
 Select cmu.Module_Id,  
     m.Module_Type as moduleType,  
     1 as modulePriority,  
        mb.Batch_Start_Date as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn  
 from Classroom_Module_Users AS cmu  
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id  
  join Modules AS m on ma.Module_Id = m.Module_Id  
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id  
  where m.Module_State IN (2,4,3) AND  
  ma.Is_Complete = 0 AND  
     ma.User_Id = @userId AND  
     (  
	 -- Draft and Completed
    (cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR  
      (  
       cmu.isSurveyAvailable = 1 AND   
       cmu.isSurveyAttended = 0 AND  
       cmu.Attendance_status = 'present'  
      )  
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
IF(@tmpCount>0)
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
IF(@tmpCount>0)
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
	VALUES('Last 180 days','enrolledDate',7,@tmpCount);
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
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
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
 Prerequesite_Module_Id as PrerequesiteModuleId,  
 Module_Id as ModuleId  
 from Module_Prerequisites where Module_Id = moduleId   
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
  






