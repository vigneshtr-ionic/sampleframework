-- New App Setting for chatSupportProviderConfiguration (language) under System Settings JSON - Setting 42
-- By Vasanth
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.chatSupportProviderConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for clientDefaults under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.chatSupportProviderConfiguration', 
		JSON_QUERY('{"enabled": true, "providerType": 1, "providerConfig": {"appId": "qtlvtba3"}, "applicableContexts": [1,3]}')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for chatSupportProviderConfiguration already present under Setting_Id = 42';
GO

-- Remove existing enableIntercom setting which is not needed any more.
UPDATE Application_settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.enableIntercom', NULL)
WHERE Setting_Id =  33 
AND JSON_VALUE(Setting_Value, '$.webEntitlements.enableIntercom') IS NOT NULL

GO


IF OBJECT_ID ('Evaluations_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluations_Deleted
	(
		Evaluation_Id INT,
		Evaluation_Name NVARCHAR(150) NOT NULL,
		Status INT NOT NULL,
		Evaluation_Type INT NOT NULL,
		Evaluation_Entity_Id INT NOT NULL,
		Evaluation_Sub_Entity_Id INT,
		Evaluation_Recurrence INT NOT NULL,
		TypeFormId VARCHAR(100),
		Created_On DATETIME,
		Updated_On DATETIME
	)
END
GO


IF OBJECT_ID ('Evaluation_Runs_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Runs_Deleted
	(
		Evaluation_Run_Id INT,
		Evaluation_Id INT,
		Evaluation_Run_Entity_Id INT,
		Evaluation_Run_Description NVARCHAR(200),
		Evaluation_Run_Type INT NOT NULL,
		Evaluation_Run_Launch_Date DATETIME NOT NULL,
		Audience_Count INT,
		Audience_Completed INT,
		Updated_On DATETIME
	)
END
GO



IF OBJECT_ID ('Evaluation_Questions_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Questions_Deleted
	(
		Evaluation_Question_Id INT,
		External_Question_Id NVARCHAR(100),
		Evaluation_Id INT NOT NULL,
		Evaluation_Category INT,
		Evaluation_Question NVARCHAR(MAX) NOT NULL,
		Evaluation_Question_Type INT NOT NULL,
		Points DECIMAL(18,5),
		Choices NVARCHAR(MAX),
		Group_Name NVARCHAR(200),
		Updated_On DATETIME
	)
END
GO



IF OBJECT_ID ('Evaluation_Audiences_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Audiences_Deleted
	(
		Evaluation_Audience_Id INT,
		Evaluation_Id INT,
		Evaluation_Run_Id INT,
		Evaluator_User_Id INT,
		Evaluatee_User_Id INT,
		Evaluation_Category INT,
		Evaluation_Status INT NOT NULL,
		Updated_On DATETIME
	)
END
GO


IF OBJECT_ID ('Evaluation_Responses_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Responses_Deleted
	(
		Evaluation_Response_Id BIGINT,
		Evaluation_Id INT,
		Evaluation_Run_Id INT,
		Evaluator_User_Id INT,
		Evaluatee_User_Id INT,
		Evaluation_Question_Id INT,
		External_Question_Id NVARCHAR(100),
		Points DECIMAL(18,5),
		Yes_Or_No BIT,
		Choice NVARCHAR(100),
		Response_Text NVARCHAR(MAX),
		Updated_On DATETIME
	)
END
GO



IF OBJECT_ID ('Evaluation_Aggregations_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Aggregations_Deleted
	(
		Evaluation_Aggregation_Id BIGINT,
		Evaluation_Id INT,
		Evaluation_Run_Id INT,
		Evaluation_Question_Id INT,
		External_Question_Id NVARCHAR(100),
		Aggregation_Type INT NOT NULL,
		Aggregation_Value DECIMAL(18,5),
		Choices NVARCHAR(MAX),
		Updated_On DATETIME
	)
END
GO


-- Add new placeholder for DIS-4447
-- START

Update Constants_Email_Types set Email_Placeholders = 'skillName,learnerName,liveModuleName,courseTypeName,moduleTerminology', Email_Header_Text = 'Dear {{learnerName}},<br/><br/>The {{moduleTerminology}} "{{liveModuleName}}" has just begun under your {{courseTypeName}}:' Where Email_Type_Id = 4
GO
-- Add new placeholder for DIS-4447
-- END


CREATE OR ALTER  PROCEDURE [dbo].[DeleteUsers]    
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

  DECLARE @whereConditionForEvaluatorUserId NVARCHAR(MAX)  
  SET @whereConditionForEvaluatorUserId = 'WHERE Evaluator_User_Id IN (' + @userIds + ')'  
  
    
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
	  
	  EXEC InsertToDeletedTable 'Module_Nomination_Invitees',@whereConditionForUser_Id;    
      DELETE FROM Module_Nomination_Invitees WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 
    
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
    
	EXEC InsertToDeletedTable 'Password_Reset_Link_Audit_Log',@whereConditionForUser_Id; 
	DELETE FROM Password_Reset_Link_Audit_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForUser_Id;    
    DELETE FROM Journey_Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	EXEC InsertToDeletedTable 'Wallet_Transactions',@whereConditionForUser_Id;    
    DELETE FROM Wallet_Transactions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	EXEC InsertToDeletedTable 'Wallet_User_Allocations',@whereConditionForUser_Id;    
    DELETE FROM Wallet_User_Allocations WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	EXEC InsertToDeletedTable 'User_Restricted_Devices',@whereConditionForUser_Id;    
    DELETE FROM User_Restricted_Devices WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	--- Evaluations Delete Start

	--- Deleting for Evalutaion Type 1 (Module evaluation). We will delete the response since it the user no longer available in the system.
	--- For module evaluation we will delete the response and audience records.
	EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluatorUserId;    

	DELETE Evaluation_Responses from
	Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id
	where Evaluation_Type = 1 and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);  

	EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluatorUserId;    

	DELETE Evaluation_Audiences from
	Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id
	where Evaluation_Type = 1 and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);  

	--- Evaluations Delete End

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


GO



CREATE OR ALTER PROCEDURE Evaluations_AddEvaluationResponseFromTypeFormResponse
	@entityId INT,
	@runEntityId INT,
	@userId INT,
	@answerJSON NVARCHAR(MAX)
AS
BEGIN

DECLARE @evaluationId INT = (select Evaluation_Id from Evaluations where Evaluation_Entity_Id = @entityId)
DECLARE @evaluationRunId INT = (select Evaluation_Run_Id from Evaluation_Runs where Evaluation_Id = @evaluationId and (Evaluation_Run_Entity_Id = @runEntityId or Evaluation_Run_Entity_Id is null))

IF @evaluationId is not null and @evaluationRunId is not null
BEGIN
	DELETE FROM Evaluation_Responses where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId and Evaluator_User_Id = @userId;

	IF NOT EXISTS (select Evaluation_Audience_Id from Evaluation_Audiences where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId and Evaluator_User_Id = @userId)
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
		VALUES
		(
			@evaluationId,
			@evaluationRunId,
			@userId,
			@userId,
			1,
			0,
			GETUTCDATE()
		)
	END

	INSERT INTO Evaluation_Responses
	(
		Evaluation_Id,
		Evaluation_Run_Id,
		Evaluator_User_Id,
		Evaluatee_User_Id,
		Evaluation_Question_Id,
		External_Question_Id,
		Points,
		Yes_Or_No,
		Choice,
		Response_Text,
		Updated_On
	)
	select
	@evaluationId,
	@evaluationRunId,
	@userId,
	@userId,
	null,
	id,
	points,
	YesOrNo,
	choice,
	text,
	GETUTCDATE()
	FROM OPENJSON (@answerJSON)  
	WITH    
	(   
		id VARCHAR(200) '$.field.id',  
		type VARCHAR(100) '$.field.type',
		points INT '$.number',
		YesOrNo BIT '$.boolean',
		choice NVARCHAR(100) '$.choice.label',
		text NVARCHAR(MAX) '$.text'
	);

	UPDATE Evaluation_Responses SET Evaluation_Question_Id = 
	(
		select Evaluation_Question_Id from Evaluation_Questions 
		where Evaluation_Id = @evaluationId and External_Question_Id = Evaluation_Responses.External_Question_Id
	)
	where
	Evaluation_Id = @evaluationId and
	Evaluation_Run_Id = @evaluationRunId and
	Evaluator_User_Id = @userId
                            
	UPDATE Evaluation_Audiences SET Evaluation_Status = 1 where Evaluator_User_Id = @userId and Evaluation_Run_Id = @evaluationRunId and Evaluation_Status = 0
	select @evaluationId as EvaluationId,@evaluationRunId as EvaluationRunId
END

END
GO


CREATE OR ALTER PROCEDURE Evaluations_AddTypeFormQuestionsFromResponseJson
	@evaluationId INT,
	@json NVARCHAR(MAX)
AS
BEGIN

		WITH cteGroups 
		AS
		(
			select
			Title as groupName,
			type,
			fields
			FROM OPENJSON (@json,'$.fields')  
			WITH 
			(   
				title NVARCHAR(4000) '$.title',
				type VARCHAR(100) '$.type',
				fields NVARCHAR(MAX) '$.properties.fields' AS JSON
			)
			where type = 'group'
		)
		INSERT INTO Evaluation_Questions
		(
			Evaluation_Id,
			External_Question_Id,
			Evaluation_Category,
			Evaluation_Question,
			Evaluation_Question_Type,
			Points,
			Choices,
			Group_Name,
			Updated_On
		)
		select 
		@evaluationId,
		id,
		1,
		Title,
		case 
			when type = 'rating' then 1
			when type = 'yes_no' then 2
			when type = 'multiple_choice' then 3
			when type = 'long_text' then 4
			when type = 'short_text' then 4
		end,
		steps,
		choices,
		null as groupName,
		GETUTCDATE()
		FROM OPENJSON (@json,'$.fields')  
		WITH 
		(   
			id VARCHAR(200) '$.id',  
			title NVARCHAR(4000) '$.title',  
			type VARCHAR(100) '$.type',
			steps INT '$.properties.steps',
			choices NVARCHAR(MAX) '$.properties.choices' AS JSON
		)
		where type <> 'group'
		UNION ALL
		select 
		@evaluationId,
		id,
		1,
		Title,
		case 
			when groupFields.type = 'rating' then 1
			when groupFields.type = 'yes_no' then 2
			when groupFields.type = 'multiple_choice' then 3
			when groupFields.type = 'long_text' then 4
		end,
		steps,
		choices,
		groupName,
		GETUTCDATE()
		FROM 
		cteGroups CROSS APPLY
		OPENJSON (fields,'$')  
		WITH 
		(   
			id VARCHAR(200) '$.id',  
			title NVARCHAR(4000) '$.title',  
			type VARCHAR(100) '$.type',
			steps INT '$.properties.steps',
			choices NVARCHAR(MAX) '$.properties.choices' AS JSON
		)groupFields


		-- Insert Aggregates For Evaluation level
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
			null,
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
END
GO


CREATE OR ALTER PROCEDURE Evaluations_GetAvgAndCountAggregatesForEntity
	@entityId INT,
	@runEntityId INT
AS
BEGIN

IF @runEntityId is null
BEGIN
	IF EXISTS
	(
		select 1 from Modules where Module_ID = @entityId and Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and JSON_VALUE(Module_Metadata,'$.syncedToEvaluations') = 1
	)
	BEGIN
		select 
		Question.Evaluation_Question_Id as QuestionId,
		Question.External_Question_Id as ExternalQuestionId,
		Evaluation_Question as Question,
		Evaluation_Question_Type as QuestionType,
		AvgAggregate.Aggregation_Value as AvgValue,
		AvgAggregate.Choices as AvgValueOfChoices,
		CountAggregate.Aggregation_Value as CountValue,
		CountAggregate.Choices as CountValueOfChoices,
		case when Evaluation_Question_Type = 4 then
		(
			select STRING_AGG(Response_Text,'~~~')
			from Evaluation_Responses
			where Evaluation_Id = Question.Evaluation_Id
			and Evaluation_Question_Id = Question.Evaluation_Question_Id
		)
		end as AllResponseTexts,
		Group_Name as GroupName
		from Evaluations 
		inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
		inner join Evaluation_Aggregations AvgAggregate on Evaluations.Evaluation_Id = AvgAggregate.Evaluation_Id and (Question.Evaluation_Question_Id = AvgAggregate.Evaluation_Question_Id or Question.External_Question_Id = AvgAggregate.External_Question_Id)
		inner join Evaluation_Aggregations CountAggregate on Evaluations.Evaluation_Id = CountAggregate.Evaluation_Id and (Question.Evaluation_Question_Id = CountAggregate.Evaluation_Question_Id or Question.External_Question_Id = CountAggregate.External_Question_Id) 
		where 
		Evaluation_Entity_Id = @entityId and
		CountAggregate.Aggregation_Type = 1 and 
		AvgAggregate.Aggregation_Type = 3 and
		CountAggregate.Evaluation_Run_Id is null and
		AvgAggregate.Evaluation_Run_Id is null
	END
	
END
ELSE
BEGIN
	IF EXISTS
	(
		select 1 from Module_Batches where Module_Id = @entityId and Batch_Id =  @runEntityId and Batch_MetaData is not null and Batch_MetaData <> '' and ISJSON(Batch_MetaData) > 0 and JSON_VALUE(Batch_MetaData,'$.syncedToEvaluations') = 1
	)
	BEGIN
		select 
		Question.Evaluation_Question_Id as QuestionId,
		Question.External_Question_Id as ExternalQuestionId,
		Evaluation_Question as Question,
		Evaluation_Question_Type as QuestionType,
		AvgAggregate.Aggregation_Value as AvgValue,
		AvgAggregate.Choices as AvgValueOfChoices,
		CountAggregate.Aggregation_Value as CountValue,
		CountAggregate.Choices as CountValueOfChoices,
		case when Evaluation_Question_Type = 4 then
		(
			select STRING_AGG(Response_Text,'~~~')
			from Evaluation_Responses
			where Evaluation_Id = Question.Evaluation_Id
			and Evaluation_Run_Id = AvgAggregate.Evaluation_Run_Id
			and Evaluation_Question_Id = Question.Evaluation_Question_Id
		)
		end as AllResponseTexts,
		Group_Name as GroupName
		from Evaluations 
		inner join Evaluation_Runs Runs on Evaluations.Evaluation_Id = Runs.Evaluation_Id
		inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
		inner join Evaluation_Aggregations AvgAggregate on Evaluations.Evaluation_Id = AvgAggregate.Evaluation_Id and Runs.Evaluation_Run_Id = AvgAggregate.Evaluation_Run_Id and (Question.Evaluation_Question_Id = AvgAggregate.Evaluation_Question_Id or Question.External_Question_Id = AvgAggregate.External_Question_Id)
		inner join Evaluation_Aggregations CountAggregate on Evaluations.Evaluation_Id = CountAggregate.Evaluation_Id and Runs.Evaluation_Run_Id = CountAggregate.Evaluation_Run_Id and (Question.Evaluation_Question_Id = CountAggregate.Evaluation_Question_Id or Question.External_Question_Id = CountAggregate.External_Question_Id) 
		where 
		Evaluation_Entity_Id = @entityId and
		CountAggregate.Aggregation_Type = 1 and 
		AvgAggregate.Aggregation_Type = 3 and
		Runs.Evaluation_Run_Entity_Id = @runEntityId
	END
	
END

END

GO


/****** Object:  StoredProcedure [dbo].[GetBatchOverlaps]    Script Date: 6/23/2020 2:13:18 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetBatchOverlaps]
	 @userIds VARCHAR(MAX),	 
	 @startDate DATETIME,
	 @endDate DATETIME,
	 @batchId INT
AS
BEGIN
	
CREATE TABLE #tblUserIds
(
	userId INT
);

INSERT INTO #tblUserIds 
   SELECT value FROM string_split(@userIds,',');


SELECT 
u.User_Id as userId,
u.User_Name as userName, 
u.First_Name  + ' ' + u.Last_Name as userFullName,
mb.Batch_Id as batchId,
mb.Batch_Name as batchName,
m.Module_Name as moduleName,
mb.Batch_Start_Date as batchStartDate,
mb.Batch_End_Date as batchEndDate
from Classroom_Module_Users cmu
JOIN Module_Batches mb on cmu.Batch_Id = mb.Batch_Id
JOIN #tblUserIds on cmu.User_Id = #tblUserIds.userId
JOIN Modules m on mb.Module_Id = m.Module_Id
JOIN Users u on cmu.User_Id = u.User_Id
WHERE 
CONVERT(date, mb.Batch_Start_Date) between CONVERT(date,@startDate) and CONVERT(date,@endDate)
OR CONVERT(date, mb.Batch_End_Date) between CONVERT(date,@startDate) and CONVERT(date,@endDate)
OR (CONVERT(date, mb.Batch_Start_Date) < CONVERT(date,@startDate) AND CONVERT(date, mb.Batch_End_Date) > CONVERT(date,@endDate))
AND cmu.Batch_Id != @batchId

END



CREATE OR ALTER  PROCEDURE GetLoginAnalyticsByUser
@startTime DATETIME,
@endTime DATETIME,
@offset INT,
@fetchCount INT,
@isReport BIT,
@fetchTotalCount BIT,
@orderBy NVARCHAR(300),
@orderByType NVARCHAR(300),
@timezoneOffsetInMins INT
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserSessionDetails
--DROP TABLE IF EXISTS #tblUserIds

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
where Login_Time >= @startTime and Logout_Time <= @endTime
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
where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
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
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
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
where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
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
where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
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
select User_Id from Users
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
where Login_Time >= @startTime and Logout_Time <= @endTime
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


/****** Object:  StoredProcedure [dbo].[GetQuizAnalyticsByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetQuizAnalyticsByUser]
GO
/****** Object:  StoredProcedure [dbo].[GetQuizAnalyticsByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

--Below Procedure is for optimising Quiz analytics by user attributes section
--By Amrit
CREATE OR ALTER       PROCEDURE [dbo].[GetQuizAnalyticsByUser]
	@quizId int,
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblUserDetails') IS NOT NULL
--    DROP TABLE #tblUserDetails


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)
SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns

EXEC(@Query)


if @isUDFFilterToBeApplied = 1 and @udfFilterJson is not null
BEGIN
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,null,null,null,null,null,null,null,null
SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'
SET @totalUserCount = (select COUNT(Participant_User_Id) from Quiz_Participants where Quiz_ID = @quizId and Participant_Status = 2 and Participant_User_Id in (select User_Id from #tblFilteredUserIds))
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(Participant_User_Id) from Quiz_Participants where Quiz_ID = @quizId and Participant_Status = 2)
END


SET @Query =
N'
insert into #tblUserDetails
select * from
(
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status,
Organisation_Meta_Data_Definitions.Field_Name as fieldName,
case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
from Users
left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants where Quiz_ID = ' + cast(@quizId as varchar(20)) + '
)'+@FilterQuery+'
) as sourcetable
PIVOT 
(
MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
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
(
select count(1)+1 from Quiz_Participants_Past_Attempts where Quiz_Id =' + cast(@quizId as varchar(20)) + ' and  Participant_User_Id = us.user_id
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
+
+ @ColumnName + '
from QuizScore_View as qsv
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
where qp.Participant_Status = 2 and qsv.ActivityId = ' + cast(@quizId as varchar(20)) + '
'
EXEC(@Query)
END

GO



CREATE OR ALTER  PROCEDURE [dbo].[InsertToDeletedTable]
	 @tableName NVARCHAR(200),
	 @whereCondition NVARCHAR(MAX)
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION
		
		DECLARE @columns NVARCHAR(MAX)
		DECLARE @query NVARCHAR(MAX)

		SET @columns = STUFF((SELECT  ',' + CONCAT(@tableName,'.',Name)
							FROM syscolumns
							WHERE Id = OBJECT_ID(@tableName) AND Name != 'Global_Row_Id' AND Name != 'Updated_On' and iscomputed <> 1
						FOR XML PATH('')), 1, 1, '')
		
		IF NOT @tableName like 'Evaluation%'
		BEGIN
			SET @query = 'INSERT INTO ' + @tableName + '_Deleted (' + @columns + ',Updated_On) SELECT ' + @columns + ',GETUTCDATE() FROM ' + @tableName + ' ' + @whereCondition + ';'
		END
		ELSE
		BEGIN
			-- For Evaluation we have to insert in delete tables based on Evaluation type
			SET @query = 'INSERT INTO ' + @tableName + '_Deleted (' + @columns + ',Updated_On) SELECT ' + @columns + ',GETUTCDATE() 
			FROM ' + @tableName + 
			' inner join Evaluations on ' + @tableName + '.Evaluation_Id = Evaluations.Evaluation_Id ' 
			+ @whereCondition + ' and Evaluation_Type = 1;'
		END



		EXEC(@query)

	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO



