

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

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

  DECLARE @whereConditionForEvaluateeUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluateeUserId = 'WHERE Evaluatee_User_Id IN (' + @userIds + ')'  
      
  UPDATE Programs SET Program_Created_By = @adminUserId WHERE Program_Created_By IN (SELECT UserId FROM @tblUserIds)      
  UPDATE Modules SET Module_Author = @adminUserId WHERE Module_Author IN (SELECT UserId FROM @tblUserIds)    
  UPDATE Module_Batches SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)  
  UPDATE Skills SET Skill_Created_By = @adminUserId WHERE Skill_Created_By IN (SELECT UserId FROM @tblUserIds)      
  Update Question_User_Responses SET User_Response_MetaData = JSON_MODIFY(User_Response_MetaData,'$.gradedByUserId',@adminUserId)  Where 
	User_Response_MetaData IS NOT NULL 
	AND User_Response_MetaData <> '' 
	AND ISJSON(User_Response_MetaData) = 1
	AND JSON_VALUE(User_Response_MetaData,'$.gradedByUserId') IN (SELECT UserId FROM @tblUserIds)  
      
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
	      
      Update Document_Activity_Details SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds);  
      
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
      
 EXEC InsertToDeletedTable 'User_Password_History',@whereConditionForUser_Id;      
    DELETE FROM User_Password_History WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
  
 EXEC InsertToDeletedTable 'User_Password_Log',@whereConditionForUser_Id;      
    DELETE FROM User_Password_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Sessions',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    EXEC InsertToDeletedTable 'User_Sessions_Archived',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions_Archived WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
      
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
  
 EXEC InsertToDeletedTable 'Learning_Context_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Learning_Context_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
     
    DELETE FROM Metrics_Value WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
   -- Will be removed once we migrated to Metrics 2.0
	IF OBJECT_ID ('Metrics_Summary', 'U') IS NOT NULL
	BEGIN
		DELETE FROM Metrics_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
	END

	DELETE FROM UDF_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    

    DELETE FROM Live_Session_To_Entity_Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
     
  -- Coaching Tables --  
  CREATE TABLE #coachingSessions  
  (  
    coachingId INT  
  );  
  
  INSERT INTO #coachingSessions  
  Select Coaching_Id from Coaching_Sessions WHERE Coach_User_Id IN (Select userId from @tblUserIds) OR Coachee_User_Id IN (Select userId from @tblUserIds)  
  
  Delete Coaching_Skill_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Attachments where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Module_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Sessions where  Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  
  
  -- Coaching Tables --  
  
 --- Evaluations Delete Start  
  
 --- Deleting for Evalutaion Type 1 (Module evaluation), Type 2 (360 degree) ,Type 3 (Standalone) and Type 4 (Journey). We will delete the response since the user no longer available in the system.  
 --- We will delete the response and audience records.  
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluatorUserId; 
 DELETE Evaluation_Responses from  
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);    
  
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluateeUserId;  
 DELETE Evaluation_Responses from  
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);
  
 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluatorUserId;
 DELETE Evaluation_Audiences from  
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);    

 --Deleting Evaluation Type 2 (360 degree)
 DELETE Evaluation_Audiences_Import from  
 Evaluation_Audiences_Import inner join Evaluations on Evaluation_Audiences_Import.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds) OR Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds)  

 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluateeUserId;     
 DELETE Evaluation_Audiences from  
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);  

  
 --- Evaluations Delete End      
  
    DELETE FROM Leaderboard_Redemption_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    -- Proctored Tables
    DELETE FROM User_FacialImage WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
	
	-- User Skill Proficiency Table
	DELETE FROM User_Skill_Progress WHERE User_Id IN (SELECT UserId FROM @tblUserIds);     
  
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
---- End of Script 1


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluationResponsesByUserForEntity
	@entityId INT,
	@runEntityId INT,
	@timezoneOffsetInMins INT
AS
BEGIN
    --DROP TABLE IF EXISTS #tblResponses
    DECLARE @Questions AS NVARCHAR (MAX);
    DECLARE @QuestionsAlias AS NVARCHAR (MAX);
    DECLARE @QuestionsColumn AS NVARCHAR (MAX);
    DECLARE @UdfSummaryColumnName AS NVARCHAR (MAX);
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @evaluationId AS INT;
    DECLARE @evaluationRunId AS INT;
    DECLARE @moduleHasBatch AS BIT;
    CREATE TABLE #tblResponses (
        User_Id           INT     ,
        Evaluation_Run_Id INT     ,
        SubmittedOn       DATETIME
    );
    DECLARE @ColumnEncrytpionEnabled AS BIT = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                               FROM   Application_Settings
                                               WHERE  Setting_Id = 41);
    SET @evaluationId = (SELECT Evaluation_Id
                         FROM   Evaluations
                         WHERE  Evaluation_Entity_Id = @entityId);
    SET @evaluationRunId = (SELECT Evaluation_Run_Id
                            FROM   Evaluation_Runs
                            WHERE  Evaluation_Id = @evaluationId
                                   AND Evaluation_Run_Entity_Id = @runEntityId);
    SET @moduleHasBatch = (SELECT TOP 1 CAST (1 AS BIT)
                           FROM   Evaluations
                                  INNER JOIN
                                  Module_Batches
                                  ON Evaluations.Evaluation_Entity_Id = Module_Batches.Module_Id
                           WHERE  Evaluation_Entity_Id = @entityId
                                  AND Evaluation_Type = 1);
    SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1;
    SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    SELECT   @Questions = ISNULL(@Questions + ',', '') + QUOTENAME(Evaluation_Question_Id)
    FROM     (SELECT DISTINCT Evaluation_Question_Id
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Evaluation_Question_Id;
    SELECT   @QuestionsAlias = ISNULL(@QuestionsAlias + ',', '') + EvaluationQuestion
    FROM     (SELECT DISTINCT CONCAT(QUOTENAME(Evaluation_Question_Id), ' as ', QUOTENAME(CONCAT(ROW_NUMBER() OVER (ORDER BY Evaluation_Question_Id), '. ', CAST (Evaluation_Question AS NVARCHAR (100))))) AS EvaluationQuestion,
                              Evaluation_Question_Id
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Evaluation_Question_Id;
    SELECT   @QuestionsColumn = ISNULL(@QuestionsColumn + ',', '') + columnName
    FROM     (SELECT DISTINCT QUOTENAME(Evaluation_Question_Id) + ' NVARCHAR(MAX)' AS columnName,
                              Evaluation_Question_Id
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Evaluation_Question_Id;
    SET @Query = 'ALTER TABLE #tblResponses ADD ' + @QuestionsColumn;
    EXECUTE (@Query);
    SET @Query = N'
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
when Question.Evaluation_Question_Type = 2 then case when Yes_Or_No = 1 then ''Yes'' when Yes_Or_No = 0 then ''No'' else ''-'' end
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
left join Evaluation_Audiences on Evaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id AND Evaluation_Responses.Evaluation_Run_Id = Evaluation_Audiences.Evaluation_Run_Id
AND Evaluation_Responses.Evaluator_User_Id = Evaluation_Audiences.Evaluator_User_ID

where 
Evaluation_Entity_Id = ' + CAST (@entityId AS VARCHAR (50)) + ' 
' + IIF (@runEntityId IS NOT NULL, ' and Evaluation_Responses.Evaluation_Run_Id = ' + CAST (@evaluationRunId AS VARCHAR (50)), '') + '

)sourceTable
PIVOT
(
	MAX(UserResponse) FOR Question in (' + @Questions + ')
)pivotTable
';
    EXECUTE (@Query);
    SET @Query = N'
select 
User_Name as [User Id], Display_Name as [User Name], ' + IIF (ISNULL(@moduleHasBatch, 0) = 1, ' Batch_Name as [Batch Name],CAST(SWITCHOFFSET(Batch_Start_Date,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Batch Start Date],CAST(SWITCHOFFSET(Batch_End_Date,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Batch End Date],', '') + IIF (@ColumnEncrytpionEnabled = 0
                                                                                                                                                                                                                                                                                                                                                                                                                                                       AND ISNULL(@moduleHasBatch, 0) = 1, 'Instructors,', '') + '
' + REPLACE(REPLACE(@QuestionsAlias, CHAR(10), ''), CHAR(13), '') + ',
CAST(SWITCHOFFSET(SubmittedOn,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Submitted On],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as [User Status],
' + @UdfSummaryColumnName + '
from
#tblResponses
inner join Users on #tblResponses.User_Id = Users.User_Id
' + CASE WHEN ISNULL(@moduleHasBatch, 0) = 1 THEN 'inner join Evaluation_Runs on  #tblResponses.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id
inner join Module_Batches on Evaluation_Runs.Evaluation_Run_Entity_Id = Module_Batches.Batch_Id and Module_Batches.Module_Id = ' + CAST (@entityId AS VARCHAR (50)) + CASE WHEN @ColumnEncrytpionEnabled = 0 THEN 'cross apply
(
	select
	STRING_AGG(Display_Name,'','') Instructors
	from Module_Batch_Instructors
	inner join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where Module_Id = Module_Batches.Module_Id and
	Batch_Id = Module_Batches.Batch_Id
)  as Instructors' ELSE '' END + '
' ELSE '' END + '
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where (Users.Is_Archived is null or Users.Is_Archived <> 1)
' + ' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' Users.Updated_On', ' Users.Display_Name');
    PRINT (@Query);
    EXECUTE (@Query);
END

GO
---- End of Script 2


-- =======================================================
-- Create Stored Procedure Template for Azure SQL Database
-- =======================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Create Date: 10/Nov/2022
-- Description: Stored procedure to take the participants of a Classroom batch based on the enrollment mode and other filters
-- =============================================
CREATE OR ALTER PROCEDURE GetClassroomParticipants
(    
	@moduleId INT ,
	@batchId INT,
	@participantMode INT,
	@searchString NVARCHAR(MAX) = NULL,
	@searchStringEncrypted NVARCHAR(150) = NULL,
	@firstName NVARCHAR(150) = NULL,
	@lastName NVARCHAR(150) = NULL,
	@email NVARCHAR(150) = NULL,
	@userName NVARCHAR(150) = NULL,
	@userNameForEncryption NVARCHAR(150) = NULL,
	@emailForEncryption  NVARCHAR(150) = NULL,
	@udfFilterJson NVARCHAR(MAX) = NULL, --'[{"fieldId":40,"fieldValue":"421,1296,2558"}]'
	@sortByField NVARCHAR(150) = NULL,
	@sortOrder NVARCHAR(10) = NULL,
	@fetchAllUsers BIT = 0,
	@offSet INT = 0,
	@fetchCount INT = 0,
	@adminUserId INT = 1,
	@isReport BIT = 0,
	@isInstructorList BIT = 0,
	@inviteList BIT = 0,
	@timezoneOffsetInMins INT,
	@totalUserCount INT = 0 OUTPUT
)
AS
BEGIN
   DECLARE @ColumnEncrytpionEnabled BIT
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)


DECLARE @displayTime BIT 
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);

SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') FROM Application_Settings WHERE Setting_Id = 41)

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

DROP TABLE IF EXISTS #tblFilteredUserIds
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);

DECLARE @isUserFilterAvailable BIT = 0;

IF(@udfFilterJson IS NOT NULL OR @firstName IS NOT NULL OR @lastName IS NOT NULL OR @userNameForEncryption IS NOT NULL  OR @emailForEncryption IS NOT NULL OR @searchStringEncrypted IS NOT NULL)
BEGIN
	SET @isUserFilterAvailable = 1;
END


-- Skill score is not part of this list
IF(@sortByField = 'skillScore')
BEGIN
	SET @sortByField = 'U.Updated_On'
END

IF((@sortByField IS NULL OR (@sortByField = 'userName' OR @sortByField = 'email')) AND ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	SET @sortByField = 'U.Updated_On'
END
ELSE
BEGIN
	IF(@sortByField = 'userDisplayName')
		SET @sortByField = 'U.Display_Name'
	ELSE IF(@sortByField = 'userName')
		SET @sortByField = 'U.User_Name'
END


IF(@isUserFilterAvailable = 1)
BEGIN
	IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
		BEGIN
			INSERT INTO #tblFilteredUserIds
				EXEC FilterUserIdsForEncryptedDB @udfFilterJson,NULL,NULL,NULL,NULL,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,NULL,NULL,NULL,NULL,@searchStringEncrypted,NULL,null,NULL
		END
	ELSE
		BEGIN
			INSERT INTO #tblFilteredUserIds
				EXEC FilterUserIds @udfFilterJson,NULL,NULL,NULL,NULL,@adminUserId,@firstName,@lastName,@userName,@email,NULL,NULL,NULL,NULL,@searchString,NULL,null,NULL
		END
END
ELSE
BEGIN
	IF(@isInstructorList = 1)
	BEGIN
		INSERT INTO #tblFilteredUserIds
			SELECT Instructor_User_Id from Module_Batch_Instructors WHERE Module_ID = @moduleId AND Batch_Id = @batchId
	END
	ELSE
	BEGIN
	IF(@inviteList = 1)
		BEGIN
			INSERT INTO #tblFilteredUserIds
					SELECT User_Id from Module_Nomination_Invitees WHERE Module_ID = @moduleId AND Batch_Id = @batchId
		END
		ELSE
			BEGIN
				INSERT INTO #tblFilteredUserIds
					SELECT User_Id from Module_Audiences WHERE Module_ID = @moduleId
			END
	END
END


IF(@isInstructorList = 1)
BEGIN
	SET @totalUserCount = (SELECT COUNT(1) FROM Module_Batch_Instructors WHERE Module_Id = @moduleId AND Batch_Id = @batchId)
END
ELSE
BEGIN
	IF(@inviteList = 1)
	BEGIN
		SET @totalUserCount = (SELECT COUNT(1) FROM Module_Nomination_Invitees WHERE Module_Id = @moduleId AND Batch_Id = @batchId AND User_Status = @participantMode)
	END 
	ELSE
	BEGIN

		SET @totalUserCount = (SELECT COUNT(ModuleAudience.userId)
		FROM
		(
			SELECT Module_Id AS moduleId,
			User_Id AS participantId,
			User_Id AS UserId,
			participantMode,
			batchId,
			Participation_Log AS participationLog,
			Published_On AS enrolledDate
			FROM Module_Audiences
			CROSS APPLY 
			( 
				SELECT 
				JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId
				UNION  
				SELECT  
				participantMode,batchId
				FROM OPENJSON(Audience_Metadata,'$.additionalBatches') 
				WITH 
				( 
					participantMode INT '$.participantMode', 
					batchId INT '$.batchId'
				) 
			)AS audMeta
		) AS ModuleAudience
		JOIN #tblFilteredUserIds ON ModuleAudience.userId = #tblFilteredUserIds.User_Id
		WHERE moduleId = @moduleId AND batchId = @batchId);
	END
END

DECLARE @Query NVARCHAR(MAX) = '';
DECLARE @dateType NVARCHAR(30)
IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'


IF(@isInstructorList = 1)
	BEGIN
		SET @Query = 'SELECT 
			Module_Id AS moduleId,
			Instructor_User_Id AS participantId,
			Email AS emailId,
			Display_Name AS participantName,
			First_Name AS userFirstName,
			CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
			Last_Name AS userLastName,
			User_Name AS userName,
			First_Name AS FirstName,
			Last_Name AS LastName,
			Email,
			U.User_Id AS UserId,
			U.User_Name AS UserName,
			'+ @UdfSummaryColumnName +'
		FROM Module_Batch_Instructors MBI
		JOIN #tblFilteredUserIds on MBI.Instructor_User_Id = #tblFilteredUserIds.User_Id
		JOIN Users U ON MBI.Instructor_User_Id = U.User_Id
		LEFT JOIN UDF_Summary on U.User_Id = UDF_Summary.User_Id
		WHERE Module_Id = '+CAST(@moduleId AS NVARCHAR(10))+ ' AND Batch_Id = '+CAST(@batchId AS NVARCHAR(10)) +'
		ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
		+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY'
	END 
ELSE
	BEGIN
		IF(@inviteList = 1)
			BEGIN
			   SET @Query = 'SELECT U.Email as emailId,
			    U.User_Id AS UserId,
				Profile_Pic as userProfileImage,
				Display_Name participantName,
				First_Name userFirstName,
				Last_Name userLastName,
				User_Name userName,
				First_Name FirstName,
				First_Name LastName,
				Profile_Pic ProfilePic,
				Email,
				User_Name UserName,
				User_Profile_Links userProfileLinks,
				CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
				'+ @UdfSummaryColumnName +' FROM Module_Nomination_Invitees MNI
				JOIN #tblFilteredUserIds ON MNI.User_Id = #tblFilteredUserIds.User_Id
				JOIN Users U on MNI.User_Id = U.User_Id
				LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id 
				WHERE MNI.User_Status = '+ CAST(@participantMode AS NVARCHAR(10)) +' AND MNI.Module_Id = '+CAST(@moduleId AS NVARCHAR(10)) +' AND MNI.Batch_Id = '+CAST(@batchId AS NVARCHAR(10))+'
				ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
				+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY';
			END
		ELSE
			BEGIN
				SET @Query = '
				SELECT ModuleAudience.*,
				U.Email as emailId,
				Profile_Pic as userProfileImage,
				Display_Name participantName,
				First_Name userFirstName,
				Last_Name userLastName,
				User_Name userName,
				First_Name FirstName,
				First_Name LastName,
				Profile_Pic ProfilePic,
				Email,
				User_Name UserName,
				User_Profile_Links userProfileLinks,
				CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
				'+ @UdfSummaryColumnName +'
				FROM
				(
					SELECT Module_Id as moduleId,
					User_Id as participantId,
					User_Id as UserId,
					participantMode,
					Audience_Metadata  as metaInfo,
					batchId,
					Participation_Log as participationLog,
					CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as enrolledDate
					FROM Module_Audiences
					cross apply 
					( 
						select 
						JSON_VALUE(Audience_Metadata,''$.participantMode'') as participantMode,
						JSON_VALUE(Audience_Metadata,''$.batchId'') as batchId
						union  
						select  
						participantMode,batchId
						from OPENJSON(Audience_Metadata,''$.additionalBatches'') 
						with 
						( 
							participantMode int ''$.participantMode'', 
							batchId int ''$.batchId''
						) 
					)as audMeta
				) AS ModuleAudience
				JOIN #tblFilteredUserIds on ModuleAudience.userId = #tblFilteredUserIds.User_Id
				JOIN Users U on ModuleAudience.userId = U.User_Id
				LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id
				WHERE moduleId = '+CAST(@moduleId AS NVARCHAR(10))+ ' AND batchId = '+CAST(@batchId AS NVARCHAR(10)) + ' AND participantMode = '+ CAST(@participantMode AS NVARCHAR(10)) +'
				ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
				+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY'
			END
	END

EXEC(@Query)
END
GO
---- End of Script 3


/****** Object:  StoredProcedure [dbo].[GetBatchListWithCounts]    Script Date: 10/31/2022 11:45:56 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetBatchListWithCounts]
	@moduleId INT, 
	@userId INT,
	@skillMasterUserContextsId INT,
	@deliverClassroomModulesSkillLevelPermission INT,
	@addClassroomModulesSkillLevelPermission INT,
	@viewClassroomModulesSkillLevelPermission INT,
	@addClassroomBatchesSkillLevelPermission INT, 
	@searchText NVARCHAR (100),
	@offset INT, 
	@fetchFutureBatches BIT, 
	@limit INT, 
	@orderBy NVARCHAR (50), 
	@orderByType NVARCHAR (4), 
	@batchesToExclude NVARCHAR (MAX), 
	@batchName NVARCHAR (MAX)=NULL, 
	@userName NVARCHAR (MAX)=NULL, 
	@email NVARCHAR (150)=NULL,
	@authorName NVARCHAR (MAX)=NULL, 
	@userNameEncrypted NVARCHAR (150)=NULL, 
	@emailEncrypted NVARCHAR (150)=NULL, 
	@authorNameEncrypted NVARCHAR (150)=NULL, 
	@status NVARCHAR (10)=NULL, 
	@startDate DATETIME=NULL, 
	@endDate DATETIME=NULL, 
	@sessionName NVARCHAR (1000)=NULL
AS
BEGIN
    DECLARE @isOnlyInstructor AS INT;
    DECLARE @isBatchCreator AS INT;
    DECLARE @batchFilterQuery AS NVARCHAR (MAX);
    DECLARE @requiredJoinsQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @filteredBatchQueryString AS NVARCHAR (MAX) = NULL;
    DECLARE @ColumnEncryptionEnabled AS BIT = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
                                               FROM   Application_Settings
                                               WHERE  Setting_Id = 41);
    DECLARE @filteredUserId AS INT = NULL;
    IF (@ColumnEncryptionEnabled = 1
        AND @userNameEncrypted IS NOT NULL)
        BEGIN
            SET @filteredUserId = (SELECT TOP 1 User_Id
                                   FROM   Users
                                   WHERE  User_Name = @userNameEncrypted);
        END
		IF (1 = ISNULL(@ColumnEncryptionEnabled, 0))
		BEGIN
		SET @batchFilterQuery = 
				IIF (@batchName IS NOT NULL AND @batchName <> '', ' batchName = ''' + @batchName + ''' AND ', '') + 
				IIF (@userNameEncrypted is not null, '(mau.User_ID = ' + CAST (ISNULL(@filteredUserId, 0) AS NVARCHAR (10)) + ') AND ','')+
				IIF (@status IS NOT NULL AND @status <> '', ' batchStatus IN ( ' + CAST (@status AS NVARCHAR (10)) + ')  AND ', '') + 
				IIF (@startDate IS NOT NULL AND @startDate <> '', ' batchStartDate >=''' + CAST (@startDate AS VARCHAR (100)) + ''' AND ', '') + 
				IIF (@endDate IS NOT NULL AND @endDate <> '', ' batchEndDate <=''' + CAST (@endDate AS VARCHAR (100)) + '''  AND ', '') + 
				IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name = ''' + @sessionName + '''  AND ', '') + 
				IIF (@authorNameEncrypted IS NOT NULL AND @authorNameEncrypted <> '', ' bau.[Display_Name] = ''' + @authorNameEncrypted + '''  AND ', '');
		END
		ELSE
		BEGIN
		SET @batchFilterQuery = 
				IIF (@batchName IS NOT NULL  AND @batchName <> '', ' batchName LIKE ''%' + @batchName + '%'' AND ', '') + 
				IIF (@userName IS NOT NULL  AND @userName <> '', '((mau.User_Name LIKE ''%' + @userName + '%'' OR mau.First_Name LIKE ''%' + @userName + '%'' OR mau.Last_Name LIKE ''%' + @userName + '%'') OR (bau.User_Name LIKE ''%' + @userName + '%'' OR bau.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'') OR (miu.User_Name LIKE ''%' + @userName + '%'' OR miu.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%''))  AND ', '') + 
				IIF (@email IS NOT NULL  AND @email <> '', ' (mau.Email LIKE ''%' + @email + '%'' OR bau.Email LIKE ''%' + @email + '%'' OR miu.Email LIKE ''%' + @email + '%'')  AND ', '') + 
				IIF (@status IS NOT NULL AND @status <> '', ' batchStatus IN (' + CAST (@status AS NVARCHAR (10)) + ')  AND ', '') + 
				IIF (@startDate IS NOT NULL  AND @startDate <> '', ' batchStartDate >=''' + CAST (@startDate AS VARCHAR (100)) + ''' AND ', '') + 
				IIF (@endDate IS NOT NULL AND @endDate <> '', ' batchEndDate <=''' + CAST (@endDate AS VARCHAR (100)) + '''  AND ', '') + 
				IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name LIKE ''%' + @sessionName + '%''  AND ', '') + 
				IIF (@authorName IS NOT NULL AND @authorName <> '', 'bau.User_Name LIKE ''%'+ @authorName +'%'' OR bau.First_Name LIKE ''%' + @authorName + '%'' OR bau.Last_Name LIKE ''%' + @authorName + '%'' OR bau.[Display_Name] LIKE ''%' + @authorName + '%''  AND ', '');
		END
		IF @batchFilterQuery IS NOT NULL
		AND @batchFilterQuery <> ''
		BEGIN
				SET @batchFilterQuery = TRIM('and ' FROM Concat('where ', @batchFilterQuery));
				SET @requiredJoinsQuery = IIF (((@userName IS NOT NULL)
				OR (@email IS NOT NULL)
				OR (@filteredUserId > 0)), ' JOIN #audienceBatchIds ma on  ma.batchId = mb.batchId  
				LEFT JOIN Users mau on ma.userId = mau.User_Id 
				LEFT JOIN Module_Batch_Instructors mbi on mb.batchId = mbi.Batch_Id
				LEFT JOIN Users miu on mbi.Instructor_User_Id = miu.User_Id', '') + IIF ((@sessionName IS NOT NULL
				AND @sessionName <> ''), ' JOIN Batch_Sessions bs on mb.batchId = bs.Batch_id ', '');
        END
    IF (@orderBy IS NULL
        OR @orderBy = '')
        BEGIN
            SET @orderBy = 'batchId';
            SET @orderByType = 'desc';
        END
    SELECT DISTINCT [permission].User_Role_Permission_Id
    INTO   #userPermissions
    FROM   User_Roles AS permission
           INNER JOIN
           Skill_Users_Mapping AS [skillUser]
           ON permission.User_Role_Name = skillUser.Skill_User_Role_Name
           INNER JOIN
           Modules AS [module]
           ON skillUser.Skill_ID = module.Skill_ID
    WHERE  [module].Module_Id = @moduleId
           AND [skillUser].User_Id = @userId
           AND [skillUser].User_Context_Id = @skillMasterUserContextsId;
    SET @isOnlyInstructor = (SELECT 1
                             WHERE  EXISTS (SELECT User_Role_Permission_Id
                                            FROM   #userPermissions
                                            WHERE  User_Role_Permission_Id = @deliverClassroomModulesSkillLevelPermission)
                                    AND NOT EXISTS (SELECT User_Role_Permission_Id
                                                    FROM   #userPermissions
                                                    WHERE  User_Role_Permission_Id = @addClassroomModulesSkillLevelPermission
                                                           OR User_Role_Permission_Id = @viewClassroomModulesSkillLevelPermission
                                                           OR User_Role_Permission_Id = @addClassroomBatchesSkillLevelPermission));
    SET @isBatchCreator = (SELECT 1
                           WHERE  EXISTS (SELECT User_Role_Permission_Id
                                          FROM   #userPermissions
                                          WHERE  User_Role_Permission_Id = @addClassroomBatchesSkillLevelPermission)
                                  AND NOT EXISTS (SELECT User_Role_Permission_Id
                                                  FROM   #userPermissions
                                                  WHERE  User_Role_Permission_Id = @addClassroomModulesSkillLevelPermission
                                                         OR User_Role_Permission_Id = @viewClassroomModulesSkillLevelPermission));
    SET @isOnlyInstructor = ISNULL(@isOnlyInstructor, 0);
    SET @isBatchCreator = ISNULL(@isBatchCreator, 0);
    SELECT COUNT([batch].[Batch_Id])
    FROM   Module_Batches AS [batch]
    WHERE  Module_Id = @moduleId
           AND ([batch].[Batch_Name] IS NOT NULL
                AND [batch].[Batch_Name] LIKE CONCAT('%', @searchText, '%'))
           AND 1 = CASE WHEN @fetchFutureBatches = 1 THEN CASE WHEN [batch].[Batch_End_Date] > GETDATE() THEN 1 ELSE 0 END ELSE 1 END
           AND [batch].[Batch_Id] NOT IN (SELECT value
                                          FROM   OPENJSON (@batchesToExclude))
           AND ((@isBatchCreator = 1
                 AND ([batch].Created_By = @userId
                      OR EXISTS (SELECT Instructor_User_Id
                                 FROM   Module_Batch_Instructors AS [moduleBatchInstructor]
                                 WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id
                                        AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id
                                        AND [moduleBatchInstructor].Instructor_User_Id = @userId)))
                OR (@isOnlyInstructor = 1
                    AND EXISTS (SELECT Instructor_User_Id
                                FROM   Module_Batch_Instructors AS [moduleBatchInstructor]
                                WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id
                                       AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id
                                       AND [moduleBatchInstructor].Instructor_User_Id = @userId))
                OR (@isOnlyInstructor = 0
                    AND @isBatchCreator = 0));
    CREATE TABLE #tblFilteredBatches (
        batchId        INT           ,
        batchName      NVARCHAR (MAX),
        batchStartDate DATETIME      ,
        batchEndDate   DATETIME      ,
        batchMetaData  NVARCHAR (MAX),
        batchStatus    INT           ,
        batchAuthorId  INT           ,
        moduleId       INT           
    );
    CREATE TABLE #audienceBatchIds (
        userId  INT,
        batchId INT
    );
    IF ((@userName IS NOT NULL
         AND @userName <> '')
        OR (@email IS NOT NULL
            AND @email <> ''))
        BEGIN
            INSERT INTO #audienceBatchIds
				SELECT User_Id,
                   audmeta.batchId
				FROM   Module_Audiences 
				CROSS APPLY (SELECT 
				JSON_VALUE(Audience_Metadata, '$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata, '$.batchId') AS batchId

				UNION ALL
				SELECT participantMode,
					batchId
				FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta
				WHERE  Module_ID = @moduleId

				UNION ALL

				SELECT Instructor_User_Id,Batch_Id from Module_Batch_Instructors WHERE Module_Id = @moduleId

        END
    SELECT [batch].[Batch_Id] AS batchId,
           [batch].[Batch_Name] AS batchName,
           [batch].[Batch_Start_Date] AS batchStartDate,
           [batch].[Batch_End_Date] AS batchEndDate,
           [batch].[Batch_MetaData] AS batchMetaData,
           [batch].[Batch_Status] AS batchStatus,
           [batch].[Created_By] AS batchAuthorId,
           [batch].[Module_Id] AS moduleId
    INTO   #moduleBatches
    FROM   Module_Batches AS [batch]
    WHERE  Module_Id = @moduleId
           AND ([batch].[Batch_Name] IS NOT NULL
                AND [batch].[Batch_Name] LIKE CONCAT('%', @searchText, '%'))
           AND 1 = CASE WHEN @fetchFutureBatches = 1 THEN CASE WHEN [batch].[Batch_End_Date] > GETDATE() THEN 1 ELSE 0 END ELSE 1 END
           AND [batch].[Batch_Id] NOT IN (SELECT value
                                          FROM   OPENJSON (@batchesToExclude))
           AND ((@isBatchCreator = 1
                 AND ([batch].Created_By = @userId
                      OR EXISTS (SELECT Instructor_User_Id
                                 FROM   Module_Batch_Instructors AS [moduleBatchInstructor]
                                 WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id
                                        AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id
                                        AND [moduleBatchInstructor].Instructor_User_Id = @userId)))
                OR (@isOnlyInstructor = 1
                    AND EXISTS (SELECT Instructor_User_Id
                                FROM   Module_Batch_Instructors AS [moduleBatchInstructor]
                                WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id
                                       AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id
                                       AND [moduleBatchInstructor].Instructor_User_Id = @userId))
                OR (@isOnlyInstructor = 0
                    AND @isBatchCreator = 0));


    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    SET @Query = 'INSERT INTO #tblFilteredBatches
    SELECT distinct mb.* from #moduleBatches mb
	INNER JOIN Users bau On bau.User_Id =  mb.batchAuthorId
	' + ISNULL(@requiredJoinsQuery, '') + ' ' + ISNULL(@batchFilterQuery, '') + '
	ORDER BY ' + @orderBy + ' ' + @orderByType + '
	OFFSET ' + CAST (@offset AS NVARCHAR (100)) + ' ROWS FETCH NEXT ' + CAST (@limit AS NVARCHAR (100)) + ' ROWS ONLY';
    EXECUTE (@Query);


    SELECT #tblFilteredBatches.*,
           Users.Display_Name AS batchAuthorName
    FROM   #tblFilteredBatches
           INNER JOIN
           USERS
           ON Users.User_Id = batchAuthorId;
    SELECT Batch_id AS batchId,
           Module_Id AS moduleId,
           Module_SessionRecord_Id AS moduleSessionRecordId,
           Session_Start_Date AS sessionStartDate,
           Session_End_Date AS sessionEndDate,
           Session_Name AS sessionName,
           Session_metadata AS iltBatchSessionMeta
    FROM   Batch_Sessions
           INNER JOIN
           #tblFilteredBatches AS mb
           ON mb.batchId = Batch_id;
    SELECT Module_ID,
           User_Id,
           participantMode,
           (SELECT attendance,
                   sessionParticipationLog,
                   participation.batchId
            FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Participation_Log
    INTO   #moduleAudiencesParticipationLogDetail
FROM   module_audiences CROSS APPLY (SELECT JSON_VALUE(Participation_Log, '$.attendance') AS attendance,
                JSON_Query(Participation_Log, '$.sessionParticipationLog') AS sessionParticipationLog,
                JSON_VALUE(Participation_Log, '$.batchId') AS batchId
            UNION
            SELECT attendance,
                sessionParticipationLog,
                batchId
            FROM   OPENJSON (Participation_Log, '$.additionalParticipationLogs') 
			WITH (
			attendance INT '$.attendance', 
			sessionParticipationLog NVARCHAR (MAX) '$.sessionParticipationLog' AS JSON,
			batchId INT '$.batchId'
			)) AS participation 
			CROSS APPLY (SELECT JSON_VALUE(Audience_Metadata, '$.participantMode') AS participantMode,
			JSON_VALUE(Audience_Metadata, '$.batchId') AS batchId
                                                                                                                                                                                                              UNION
																																																				SELECT participantMode, batchId																																													FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta
           INNER JOIN
           #tblFilteredBatches AS moduleBatch
           ON audMeta.batchId = moduleBatch.batchId
    WHERE  module_audiences.Module_ID = @moduleId
           AND audMeta.batchId = participation.batchId;
    SELECT  ma.Module_Id,
			ma.User_Id,
			mb.Batch_Id,
			CAST (ma.participantMode AS INT) AS Batch_user_status,
			CASE WHEN ISJSON(ma.participation_log) > 0
			AND (JSON_VALUE(ma.Participation_log, '$.sessionParticipationLog') IS NULL
			OR JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.sessionParticipationLog') = '[]')
			AND JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.attendance') = 0 THEN 'present' WHEN ISJSON(ma.participation_log) > 0
			AND (SELECT CAST (JSON_VALUE(Setting_Value, '$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT)
			FROM   Application_Settings
			WHERE  Setting_Id = 44) = 0
			AND EXISTS (SELECT attendance
			FROM   OPENJSON (JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.sessionParticipationLog')) WITH (attendance INT '$.attendance')
			WHERE  attendance = 0) THEN 'present' WHEN ISJSON(ma.participation_log) > 0
			AND (SELECT CAST (JSON_VALUE(Setting_Value, '$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT)
			FROM   Application_Settings
			WHERE  Setting_Id = 44) = 1
			AND (0 = ALL (SELECT attendance
                                                                                                                                                                                                  FROM   OPENJSON (JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.sessionParticipationLog')) WITH (attendance INT '$.attendance'))) THEN 'present' ELSE 'absent' END AS Attendance_status,
           mb.Batch_Status AS batchStatus
    INTO   #classroomModuleUsers
    FROM   #moduleAudiencesParticipationLogDetail AS ma
           LEFT OUTER JOIN
           Module_Batches AS mb
           ON CAST (JSON_VALUE(ISNULL(NULLIF (ma.Participation_Log, ''), '{}'), '$.batchId') AS INT) = mb.batch_id
           LEFT OUTER JOIN
           Module_Nomination_Invitees AS nmi
           ON nmi.Batch_Id = mb.Batch_Id
              AND nmi.User_Id = ma.User_Id
              AND nmi.User_Status = 1
    WHERE  ma.Module_ID = @moduleId
           AND nmi.User_Id IS NULL;
    SELECT *
    FROM   #classroomModuleUsers;
    SELECT invite.*
    FROM   Module_Nomination_Invitees AS invite
           INNER JOIN
           #tblFilteredBatches AS mb
           ON mb.batchId = invite.batch_id
           LEFT OUTER JOIN
           #classroomModuleUsers AS clUsers
           ON invite.Module_Id = clUsers.Module_Id
              AND invite.Batch_Id = clUsers.Batch_Id
              AND invite.User_Id = clUsers.User_Id
    WHERE  invite.Module_ID = @moduleId;
END
GO
---
---<<< End of Script 3 >>>---


---- End of Script 4


ALTER TABLE [dbo].[FlashCard_Page_Items]
	ADD [Item_Metadata] [nvarchar](max) NOT NULL
	CONSTRAINT [DF_Item_MetaData] DEFAULT '';
GO
ALTER TABLE [dbo].[FlashCard_Page_Items_Archive]
	ADD [Item_MetaData] [nvarchar](max) NOT NULL DEFAULT '';
GO
ALTER TABLE [dbo].[FlashCard_Page_Items_DELETED]
	ADD [Item_MetaData] [nvarchar](max) NOT NULL DEFAULT '';
GO
---- End of Script 5


IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'ru')
BEGIN
	PRINT N'Adding Russian русский as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('ru', N'Russian русский')
END
ELSE
	PRINT N'Russian русский ALREADY ADDED as a language on Disprz'
GO
---- End of Script 6


IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.skillingFramework') AS NVARCHAR(max)) FROM Application_settings WHERE Setting_Id = 47) IS NULL
BEGIN
	PRINT 'Adding new setting for client skilling framework configuration under Setting_Id = 47';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.skillingFramework',JSON_QUERY('[]'))
	WHERE Setting_Id = 47;
END
ELSE 
	PRINT 'Setting for client skilling framework configuration already present under Setting_Id = 47';
GO 
---- End of Script 7


update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.userNameEncoded',cast(0 as bit)) where Setting_Id = 41

GO
---- End of Script 8


DECLARE @metaData NVARCHAR(MAX) = (SELECT Configuration_MetaData FROM Constants_Email_Types WHERE Email_Type_Id = 33)
DECLARE @canIncludeMandatoryModule bit = (SELECT CAST(ISNULL(JSON_VALUE(@metaData,'$.toIncludeMandatoryModules'),0) AS BIT))

IF @canIncludeMandatoryModule = 1 OR EXISTS(SELECT value FROM OPENJSON(@metaData,'$.enrollmentTypes') WHERE value = 1)
BEGIN
	UPDATE Constants_Email_Types
	SET Configuration_MetaData = JSON_MODIFY(Configuration_MetaData,'$.toIncludeMandatoryModules',CAST(1 as bit))
	WHERE Email_Type_Id = 33
END
GO
---- End of Script 9

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER FUNCTION [dbo].[SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill]
( @UserId INT, @SkillId INT, @EvaluationCategory INT, @EvaluationId INT = 0, @EvaluationRunId INT = 0)          
RETURNS DECIMAL(18,2)          
AS          
BEGIN          
	DECLARE @appraisalScore DECIMAL(18,2);
			
	--table for calculating guided scale score        
	DECLARE @tblEvaluationQuestionsWithChoices table        
	(        
	 points decimal(18,2),        
	 Evaluation_QuestionId INT,        
	 Evaluation_Skill_Id INT,        
	 Evaluation_Category INT,        
	 label nvarchar(300),        
	 TargetChoice bit      
	 )        
			
	INSERT INTO @tblEvaluationQuestionsWithChoices        
	SELECT         
	a.points,      
	Evaluation_Question_Id,        
	Evaluation_Skill_Id,        
	Evaluation_Category,        
	a.label,        
	CASE WHEN isTarget='true' THEN cast(1 AS BIT) ELSE cast(0 AS BIT) END      
	FROM Evaluation_Questions        
	CROSS APPLY        
	OPENJSON(Choices)        
	WITH        
	 (       
	  points decimal(18,2) '$.points',      
	  label  NVARCHAR(2000) '$.label',        
	  isTarget NVARCHAR(100) '$.isTarget'        
	 ) a        
	WHERE Evaluation_Skill_Id = @SkillId   
	AND   Evaluation_Category = @evaluationCategory        
	AND   (Evaluation_Question_Sub_Type = 1 AND Evaluation_Question_Type = 3) 

	SET @appraisalScore = (   
		SELECT AVG(score) FROM (  
		    --points for rating 10, yes/no and LIKERT questions            
		    SELECT (r.Points/8) as score           
		    FROM Evaluation_Responses r           
		    INNER JOIN Evaluation_Questions q on r.Evaluation_Id=q.Evaluation_Id
		    AND r.Evaluation_Question_Id=q.Evaluation_Question_Id                
		    INNER JOIN Evaluations e on e.Evaluation_Id=r.Evaluation_Id                
		    WHERE Evaluation_Skill_Id = @skillId AND Evaluatee_User_Id=@userId           
		    AND e.Evaluation_Type=2 AND q.Evaluation_Category=@EvaluationCategory 
			AND Evaluation_Question_Type != 4--ignore text
		    AND (
				Evaluation_Question_Type = 2 --yes/no
				OR (Evaluation_Question_Type = 1 AND q.Points = 10)--rating 10		    
				OR (Evaluation_Question_Type = 3 AND Evaluation_Question_Sub_Type != 1)--ignore guided scale 
				)
			AND (@EvaluationId = 0 OR r.Evaluation_Id = @EvaluationId)
			AND (@EvaluationRunId = 0 OR r.Evaluation_Run_Id = @EvaluationRunId)
		    UNION ALL 
		   
		    --points for rating 5
		    SELECT (r.Points/4) as score           
		    FROM Evaluation_Responses r           
		    INNER JOIN Evaluation_Questions q on r.Evaluation_Id=q.Evaluation_Id             
		    AND r.Evaluation_Question_Id=q.Evaluation_Question_Id                
		    INNER JOIN Evaluations e on e.Evaluation_Id=r.Evaluation_Id                
		    WHERE Evaluation_Skill_Id = @skillId AND Evaluatee_User_Id=@userId           
		    AND e.Evaluation_Type=2 AND q.Evaluation_Category=@EvaluationCategory   
		    AND (Evaluation_Question_Type = 1 AND q.Points = 5)
			AND (@EvaluationId = 0 OR r.Evaluation_Id = @EvaluationId)
			AND (@EvaluationRunId = 0 OR r.Evaluation_Run_Id = @EvaluationRunId)
		   
		    UNION ALL  
		  
		    --points for guided scale            
		    SELECT (CASE WHEN points/Target <= 1.25 THEN points/Target ELSE 1.25 END) as score 
		    FROM (      
				SELECT c.points,        
				(        
				 SELECT points FROM @tblEvaluationQuestionsWithChoices   
				 WHERE TargetChoice = 1 AND Evaluation_QuestionId = Evaluation_Question_Id  
				) AS Target  
				FROM Evaluation_Responses r  
				INNER JOIN @tblEvaluationQuestionsWithChoices c ON r.Evaluation_Question_Id = Evaluation_QuestionId        
				AND r.Choice = label  
				WHERE Evaluation_Skill_Id = @SkillId   
				AND   Evaluatee_User_Id = @UserId   
				AND   Evaluation_Category = @evaluationCategory  
				AND (@EvaluationId = 0 OR r.Evaluation_Id = @EvaluationId)
				AND (@EvaluationRunId = 0 OR r.Evaluation_Run_Id = @EvaluationRunId)
		   ) AS t 
		) AS t1  
	)                
                     
    RETURN @appraisalScore * 100;          
                
END    

Go

---- End of Script 10

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER   FUNCTION [dbo].[SkillScoring_Get360AssessmentsScoreForUserSkill]    
	( @UserId INT, @SkillId INT, @EvaluationId INT = 0, @EvaluationRunId INT = 0 )    
RETURNS DECIMAL(18,2)    
AS    
BEGIN    
	DECLARE @360DegreeFeedbackScore DECIMAL(18,2) = 0;
    DECLARE @json NVARCHAR(4000) =         
		(SELECT TOP 1 Setting_Value FROM Application_Settings WHERE Setting_Id = 47);      
      
	-- Gets the appraisal weightages based of Leadership Role
	DECLARE @leadershipRoleUDFId INT= CAST (JSON_VALUE(@json, '$.leadershipRoleUDFId') AS INT)      
	DECLARE @leadershipRoleListItemId INT = 
		(SELECT CAST (Field_Value AS INT) FROM User_Meta_Data WHERE Field_Id = @leadershipRoleUDFId AND User_Id = @userId);    
	DECLARE @selfAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @peerAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @reporteeAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @managerAppraisalWeight DECIMAL(18,2) =0            
	SELECT @selfAppraisalWeight=Feedback_Self_weightage, 
	       @peerAppraisalWeight=Feedback_Peer_weightage, 
		   @managerAppraisalWeight=Feedback_Manager_weightage,      
	       @reporteeAppraisalWeight=Feedback_Reportee_weightage 
    FROM   Leadership_Role_Weightages WHERE List_Item_Id = @leadershipRoleListItemId;      
    
	--self    
	DECLARE @selfAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,1, @EvaluationId, @EvaluationRunId);
	--peer    
	DECLARE @peerAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,2, @EvaluationId, @EvaluationRunId);
	--reportee, Using 4 as we need this data from Evaluatee perspective
	DECLARE @reporteeAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,4, @EvaluationId, @EvaluationRunId);
	--manager, Using 3 as we need this data from Evaluatee perspective
	DECLARE @managerAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,3, @EvaluationId, @EvaluationRunId);    
    
	DECLARE @Nr DECIMAL(18,2) = 0;
	DECLARE @Dr DECIMAL(18,2) = 0;
	IF @selfAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@selfAppraisalWeight * @selfAppraisalScore);    
		SET @Dr = @Dr + @selfAppraisalWeight;  
		--PRINT CONCAT('@selfAppraisalWeight * @selfAppraisalScore = ', @selfAppraisalWeight, ' * ', @selfAppraisalScore);
	END    
	IF @peerAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@peerAppraisalWeight * @peerAppraisalScore);    
		SET @Dr = @Dr + @peerAppraisalWeight;    
		--PRINT CONCAT('@peerAppraisalWeight * @peerAppraisalScore = ', @peerAppraisalWeight, ' * ', @peerAppraisalScore);
	END    
	IF @reporteeAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@reporteeAppraisalWeight * @reporteeAppraisalScore);    
		SET @Dr = @Dr + @reporteeAppraisalWeight;    
		--PRINT CONCAT('@reporteeAppraisalWeight * @reporteeAppraisalScore = ', @reporteeAppraisalWeight, ' * ', @reporteeAppraisalScore);
	END    
	IF @managerAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@managerAppraisalWeight * @managerAppraisalScore);    
		SET @Dr = @Dr + @managerAppraisalWeight;    
		--PRINT CONCAT('@managerAppraisalWeight * @managerAppraisalScore = ', @managerAppraisalWeight, ' * ', @managerAppraisalScore);
	END    

	IF @Dr > 0
	BEGIN
		SET @360DegreeFeedbackScore = @Nr / @Dr;
	END

	RETURN @360DegreeFeedbackScore;    
    
END;
GO

---- End of Script 11

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE  OR ALTER  PROCEDURE [dbo].[SkillScoring_CheckAndUpdateSkillScoreForUser] 
	@UserId INT,
	@SkillId INT,
	@DEBUG INT = 0,
	@DEG_360_Score DECIMAL(18, 2) = NULL
AS
BEGIN

	DECLARE @CountOfModulesEnrolledUnderSkill INT = 
		(SELECT COUNT(MA.Module_ID) FROM Module_Audiences MA
		INNER JOIN Modules M ON M.Module_ID = MA.Module_ID
		WHERE MA.User_Id = @UserId AND M.Skill_ID = @SkillId);

	-- Compute each individual Score - Deg_360_Assessments_Score, 
	-- Learning_Discipline_Score, Learning_Curiosity_Score, Learning_Effectiveness_Score
	DECLARE @New360AssessmentsScore DECIMAL(18,2) = 
	ISNULL(
        @DEG_360_Score,
        dbo.SkillScoring_Get360AssessmentsScoreForUserSkill(@UserId, @SkillId, DEFAULT, DEFAULT)
    );
	DECLARE @NewLearningDisciplineScore DECIMAL(18,2) = 0;
	DECLARE @NewLearningCuriosityScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetLearningCuriosityScoreForUserSkill(@UserId, @SkillId);
	DECLARE @NewLearningEffectivenessScore DECIMAL(18,2) = 
		(SELECT ISNULL(CAST (AVG(V.UserScorePercentage) AS DECIMAL(18,2)), 0)
		FROM ActivityScores_View V
		INNER JOIN Module_Activities_Mapping MAM ON MAM.Activity_ID = V.ActivityId
		INNER JOIN Modules M on M.Module_ID = MAM.Module_ID
		WHERE V.UserId = @UserId AND M.Skill_ID = @SkillId);

	IF @CountOfModulesEnrolledUnderSkill > 0 
	BEGIN
		-- @NewLearningDisciplineScore = coursescompleted / @CountOfModulesEnrolledUnderSkill
		SELECT @NewLearningDisciplineScore = CAST(COUNT(MA.Module_ID) AS DECIMAL(18,2)) * 100 / @CountOfModulesEnrolledUnderSkill
		FROM Module_Audiences MA INNER JOIN Modules M ON M.Module_ID = MA.Module_ID
		WHERE MA.User_Id = @UserId AND M.Skill_ID = @SkillId AND MA.Is_Complete = 1;
	END

	IF @DEBUG = 1
	BEGIN
		PRINT CONCAT('@New360AssessmentsScore = ', @New360AssessmentsScore);
		PRINT CONCAT('@NewLearningDisciplineScore = ', @NewLearningDisciplineScore);
		PRINT CONCAT('@NewLearningCuriosityScore = ', @NewLearningCuriosityScore);
		PRINT CONCAT('@NewLearningEffectivenessScore = ', @NewLearningEffectivenessScore);
	END

	DECLARE @json NVARCHAR(4000) = 
		(SELECT TOP 1 Setting_Value FROM Application_Settings WHERE Setting_Id = 47);

	-- Compute @NewLearningAgilityScore 
	DECLARE @LearningDisciplineWeights DECIMAL(5,2) = CAST(JSON_VALUE(@json, '$.weightsForLearningAgilityScore.learningDiscipline') AS DECIMAL(5,2));
	DECLARE @LearningCuriosityWeights DECIMAL(5,2) = CAST(JSON_VALUE(@json, '$.weightsForLearningAgilityScore.learningCuriosity') AS DECIMAL(5,2));
	DECLARE @learningEffectivenessWeights DECIMAL(5,2) = CAST(JSON_VALUE(@json, '$.weightsForLearningAgilityScore.learningEffectiveness') AS DECIMAL(5,2));
	
	DECLARE @NewLearningAgilityScore DECIMAL(18,2) = (
		(@NewLearningDisciplineScore * @LearningDisciplineWeights) + 
		(@NewLearningCuriosityScore * @LearningCuriosityWeights) +
		(@NewLearningEffectivenessScore * @learningEffectivenessWeights)
 	);
	DECLARE @assessmentCount INT = (SELECT COUNT(V.UserScorePercentage)
                                                            FROM ActivityScores_View V
                                                            INNER JOIN Module_Activities_Mapping MAM ON MAM.Activity_ID = V.ActivityId
                                                            INNER JOIN Modules M on M.Module_ID = MAM.Module_ID
                                                            WHERE V.UserId = @UserId AND M.Skill_ID = @SkillId);
	IF @assessmentCount = 0
	BEGIN
		SET @NewLearningAgilityScore = (
			((@NewLearningDisciplineScore * @LearningDisciplineWeights) + (@NewLearningCuriosityScore * @LearningCuriosityWeights))/
			 (@LearningDisciplineWeights + @LearningCuriosityWeights)
		)
	END
	-- Compute @NewSkillScore
	DECLARE @NewSkillScore DECIMAL(18,2) = (
		(@NewLearningAgilityScore * CAST (JSON_VALUE(@json, '$.weightsForSkillScore.learningAgility') AS DECIMAL(5,2))) + 
		(@New360AssessmentsScore * CAST (JSON_VALUE(@json, '$.weightsForSkillScore.feedback360Degree') AS DECIMAL(5,2))) 
	);

	IF @DEBUG = 1
	BEGIN
		PRINT CONCAT('@NewLearningAgilityScore = ', @NewLearningAgilityScore);
		PRINT CONCAT('@NewSkillScore = ', @NewSkillScore);
	END

	-- Check if record exists in User_Skill_Scoring_Components 
	IF EXISTS (SELECT 1 FROM User_Skill_Scoring_Components 
			   WHERE USER_Id = @UserId AND SKill_Id = @SkillId)
	BEGIN
		-- check if the new computed scores are different and if so update
		IF NOT EXISTS (SELECT 1 FROM User_Skill_Scoring_Components 
			   WHERE USER_Id = @UserId AND SKill_Id = @SkillId 
			   AND Deg_360_Assessments_Score = @New360AssessmentsScore 
			   AND Learning_Discipline_Score = @NewLearningDisciplineScore 
			   AND Learning_Curiosity_Score = @NewLearningCuriosityScore 
			   AND Learning_Effectiveness_Score = @NewLearningEffectivenessScore
			   AND Learning_Agility_Score = @NewLearningAgilityScore)
		BEGIN
			-- Update User_Skill_Scoring_Components with new values
			UPDATE User_Skill_Scoring_Components 
			SET    Deg_360_Assessments_Score = @New360AssessmentsScore,
				   Learning_Discipline_Score = @NewLearningDisciplineScore,
				   Learning_Curiosity_Score = @NewLearningCuriosityScore,
				   Learning_Effectiveness_Score = @NewLearningEffectivenessScore,
				   Learning_Agility_Score = @NewLearningAgilityScore,
				   Updated_On = GETUTCDATE()
			WHERE  USER_Id = @UserId AND SKill_Id = @SkillId;

			-- update Skill_Users_Mapping with new Skill Score
			UPDATE Skill_Users_Mapping
			SET    Current_Skill_Score = @NewSkillScore,
			       Previous_Skill_Score = Current_Skill_Score,
				   Skill_Score_Updated_On = GETUTCDATE()
			WHERE Skill_ID = @SkillId AND User_Id = @UserId
			AND   User_Context_Id = 2 -- LEARNER Context record;
		END
	END
	ELSE -- Else if no User_Skill_Scoring_Components record exists
	BEGIN
		-- INSERT INTO User_Skill_Scoring_Components
		INSERT INTO [dbo].[User_Skill_Scoring_Components]
				   ([User_Id]
				   ,[Skill_Id]
				   ,[Deg_360_Assessments_Score]
				   ,[Learning_Discipline_Score]
				   ,[Learning_Curiosity_Score]
				   ,[Learning_Effectiveness_Score]
				   ,[Learning_Agility_Score]
				   ,[Updated_On])
			 VALUES
				   (@UserId
				   ,@SkillId
				   ,@New360AssessmentsScore
				   ,@NewLearningDisciplineScore
				   ,@NewLearningCuriosityScore
				   ,@NewLearningEffectivenessScore
				   ,@NewLearningAgilityScore
				   ,GETUTCDATE())

		-- update Skill_Users_Mapping with new Skill Score
			UPDATE Skill_Users_Mapping
			SET    Current_Skill_Score = @NewSkillScore,
			       Skill_Score_Updated_On = GETUTCDATE()
			WHERE Skill_ID = @SkillId AND User_Id = @UserId
			AND   User_Context_Id = 2 -- LEARNER Context record;
	END

END
GO

---- End of Script 12
