SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Assignment_Rubrics', 'U') IS NULL
BEGIN
CREATE TABLE [dbo].[Assignment_Rubrics](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Rubric_Id] [int] IDENTITY(1,1) NOT NULL,
	[Question_Id] [int] NOT NULL,
	[Rubric_Definition] [nvarchar](max) NOT NULL,
	[Created_By] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[Target_Score] [decimal](18, 2) NOT NULL,
	[Weightage] [decimal](18, 2) NOT NULL,
 CONSTRAINT [PK_Assignment_Rubrics] PRIMARY KEY CLUSTERED 
(
	[Rubric_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

ALTER TABLE [dbo].[Assignment_Rubrics] ADD  CONSTRAINT [DF_Assignment_Rubrics_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
END
GO


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Assignment_Rubrics_DELETED', 'U') IS NULL
BEGIN
CREATE TABLE [dbo].[Assignment_Rubrics_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Rubric_Id] [int] NOT NULL,
	[Question_Id] [int] NOT NULL,
	[Rubric_Definition] [nvarchar](max) NOT NULL,
	[Created_By] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[Target_Score] [decimal](18, 2) NOT NULL,
	[Weightage] [decimal](18, 2) NOT NULL,
 CONSTRAINT [PK_Assignment_Rubrics_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]


ALTER TABLE [dbo].[Assignment_Rubrics_DELETED] ADD  CONSTRAINT [DF_Assignment_Rubrics_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

END
GO



--Below script is pre-defined assignment rubric templates for Client - 'Cactus'
--UPDATE Application_Settings SET setting_value = JSON_MODIFY(setting_value,'$."clientDefaults"."assignmentRubricTemplates"',JSON_QUERY('[{"name":"Scorecard_Basic writing training","id":1,"rubricParameters":[{"rubricDefinition":"Scientific Content","targetScore":4,"weightage":30},{"rubricDefinition":"Writing,Language and Grammar","targetScore":3,"weightage":30},{"rubricDefinition":"Attention to detail","targetScore":2,"weightage":20},{"rubricDefinition":"Tables and figures","targetScore":2,"weightage":10},{"rubricDefinition":"Formatting and visual appeal","targetScore":4,"weightage":5},{"rubricDefinition":"Process compliance","targetScore":2,"weightage":5}]},{"name":"Scorecard_MC/MI writing training","id":2,"rubricParameters":[{"rubricDefinition":"Scientific Content","targetScore":4,"weightage":30},{"rubricDefinition":"Writing,Language and Grammar","targetScore":4,"weightage":30},{"rubricDefinition":"Attention to detail","targetScore":4,"weightage":20},{"rubricDefinition":"Formatting and visual appeal","targetScore":4,"weightage":10},{"rubricDefinition":"Tables and figures","targetScore":4,"weightage":5},{"rubricDefinition":"Process compliance","targetScore":4,"weightage":5}]},{"name":"Editor Scorecard","id":3,"rubricParameters":[{"rubricDefinition":"Comprehension","targetScore":4,"weightage":33},{"rubricDefinition":"Language","targetScore":4,"weightage":33},{"rubricDefinition":"ATD","targetScore":4,"weightage":14},{"rubricDefinition":"Process compliance","targetScore":4,"weightage":20}]},{"name":"Reviewer Scorecard","id":4,"rubricParameters":[{"rubricDefinition":"Comprehension","targetScore":4,"weightage":25},{"rubricDefinition":"Language","targetScore":4,"weightage":25},{"rubricDefinition":"ATD","targetScore":4,"weightage":10},{"rubricDefinition":"Process compliance","targetScore":4,"weightage":15},{"rubricDefinition":"QI and QI comments ","targetScore":4,"weightage":25}]},{"name":"Copyediting-Reviewer Scorecard","id":5,"rubricParameters":[{"rubricDefinition":"Style","targetScore":4,"weightage":25},{"rubricDefinition":"Language","targetScore":4,"weightage":25},{"rubricDefinition":"ATD","targetScore":4,"weightage":10},{"rubricDefinition":"Comment Writing","targetScore":4,"weightage":15},{"rubricDefinition":"QI","targetScore":4,"weightage":25}]},{"name":"Copy Edit - Language","id":6,"rubricParameters":[{"rubricDefinition":"Language","targetScore":4,"weightage":60},{"rubricDefinition":"ATD","targetScore":4,"weightage":40}]},{"name":"Copy Edit - Style","id":7,"rubricParameters":[{"rubricDefinition":"Style","targetScore":4,"weightage":60},{"rubricDefinition":"Comment Writing","targetScore":4,"weightage":40}]},{"name":"Copy Edit - L&S","id":8,"rubricParameters":[{"rubricDefinition":"Style","targetScore":4,"weightage":30},{"rubricDefinition":"Language","targetScore":4,"weightage":30},{"rubricDefinition":"ATD","targetScore":4,"weightage":20},{"rubricDefinition":"Comment writing","targetScore":4,"weightage":20}]}]')) where Setting_Id = 42
--GO


/****** Object:  Table [dbo].[Entity_User_Defined_Field_Associations]    Script Date: 05/10/20 12:43:32 PM ******/
IF OBJECT_ID ('Entity_User_Defined_Field_Associations', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Entity_User_Defined_Field_Associations](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Context_Id] [int] NOT NULL,
		[Context_Type] [int] NOT NULL,
		[Field_Id] [int] NOT NULL,
		[List_Item_Id] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Entity_User_Defined_Field_Associations] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[Entity_User_Defined_Field_Associations] ADD  CONSTRAINT [DF_Entity_User_Defined_Field_Associations_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'1- Banner; 2 - Journey; 3 - Team' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Entity_User_Defined_Field_Associations', @level2type=N'COLUMN',@level2name=N'Context_Type'

END

IF OBJECT_ID ('Entity_User_Defined_Field_Associations_DELETED', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Entity_User_Defined_Field_Associations_DELETED](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Context_Id] [int] NOT NULL,
		[Context_Type] [int] NOT NULL,
		[Field_Id] [int] NOT NULL,
		[List_Item_Id] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Entity_User_Defined_Associations_DELETED] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[Entity_User_Defined_Field_Associations_DELETED] ADD  CONSTRAINT [DF_Entity_User_Defined_Associations_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	
	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'1- Banner; 2 - Journey; 3 - Team' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Entity_User_Defined_Field_Associations_DELETED', @level2type=N'COLUMN',@level2name=N'Context_Type'

END

-- update SCRIPT to add Banner ID to existing Banners on App Setting JSON
-- Getting Only the 'banners' JSON array into a variable
DECLARE @banners NVARCHAR(MAX) = 
(SELECT JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.banners') 
FROM Application_Settings where Setting_Id = 34)

-- Adding bannerId prop as 1,2,3.. to each item on 'banners' JSON array and
-- concatenating the items back into a JSON array string
DECLARE @modifiedBanners NVARCHAR(MAX) = 
(SELECT CONCAT('[', STRING_AGG(JSON_MODIFY([value], '$.bannerId', CAST([key] AS INT) + 1), ','), ']')
FROM OPENJSON(@banners) WHERE JSON_VALUE([value], '$.bannerId') IS NULL)

IF @modifiedBanners <> '[]'
BEGIN
	PRINT 'Appending Banner IDs to existing banner elements';

	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.banners', JSON_QUERY(@modifiedBanners)) 
	WHERE Setting_Id = 34;
END
ELSE
BEGIN
	PRINT 'Banner IDs already added!';
END
GO


/****** Object:  View [dbo].[Assignment_Scores_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[Assignment_Scores_View]
GO
/****** Object:  View [dbo].[Assignment_Scores_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER  VIEW [dbo].[Assignment_Scores_View] as

WITH cteAssignmentMetaData AS
(
	SELECT Assignment_Id,
	SUM(Total_Score) as Total_Score,
	MAX(cast(cast(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) as INT)) as allowGrading
	FROM Assignments as ass
	CROSS APPLY OPENJSON(Grading_Settings, '$.grades')
	WITH (Total_Score FLOAT '$.maxPoint')
	WHERE Grading_Settings!='' 
	group by Assignment_Id
),
cteParticipantResponses AS 
(
  SELECT 
  asp.Assignment_Id,
  asp.Participant_User_Id,
  MAX(asp.Participant_Status) as Participant_Status,
  SUM(UserScore) as User_Score,
  SUM(avgGrade) as Avg_Score,
  MAX(Comment) as Comment
  FROM Assignment_Participants as asp
  left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
  inner join Question_User_Responses as qsr on qc.Question_Id = qsr.Question_Id and qsr.User_Id = asp.Participant_User_Id
  CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'{"grade":null,"comment":null}'), '$') 
  WITH (
  UserScore decimal(18,2) '$.grade',
  Comment nvarchar(max) '$.comment',
  avgGrade decimal(18,2) '$.averageGrade'
  )
  group by asp.Assignment_Id,asp.Participant_User_Id
)

SELECT
amd.Assignment_Id as Activity_Id,
pr.Participant_User_Id as User_Id,
amd.Total_Score as Total_Score,
pr.User_Score as User_Score,
pr.Avg_Score as Avg_Score,
pr.Comment as Comment,
CASE WHEN pr.Participant_Status is null THEN 0
	ELSE
		CASE WHEN pr.Participant_Status = 1 THEN 1 
		ELSE
			CASE WHEN pr.Participant_Status = 2 AND allowGrading = 1
			THEN 
				case when pr.User_Score is not null then 4 else 3 end
			ELSE
				case when pr.Comment  is not null then 6 else 5 end
			 END
	END
 END AS Participant_Status

FROM cteAssignmentMetaData as amd
inner join cteParticipantResponses as pr on pr.Assignment_Id=amd.Assignment_Id 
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

	EXEC InsertToDeletedTable 'Learning_Context_User_Mapping',@whereConditionForUser_Id;    
      DELETE FROM Learning_Context_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 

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



CREATE OR ALTER       PROCEDURE [dbo].[GetAssignmentAnalytics]
	@assignmentId INT,
	@isPaginated bit = 0,
	@adminUserId INT,
	@offSet INT = 0,
	@rowCount INT = 100,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@viewType INT = 10,
	@isReport BIT = 0,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@searchText NVARCHAR(150) = null
AS
BEGIN

	DECLARE @Query AS NVARCHAR(MAX);
	DECLARE @totalGrading  decimal(18,2);

	DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = @assignmentId);

	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)
	insert into #tblFilteredUserIds
	EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,null,null,@searchText

	CREATE TABLE #tblUserIds ( UserId INT )
	  
	INSERT INTO #tblUserIds  
	SELECT DISTINCT Module_Audiences.User_Id FROM Module_Audiences 
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Module_Audiences.User_Id
	WHERE Module_ID = @moduleId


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
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
	) as sourcetable
	PIVOT 
	(
	MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable
	'
	EXEC(@Query)


	SET @totalGrading = 
	(
		select SUM(cast(ROUND(maxPoint,2) as decimal(18,2))) from Assignments 
		CROSS APPLY
		OPENJSON(Grading_Settings,'$.grades')
		WITH
		(
			maxPoint VARCHAR(10) '$.maxPoint'
		)
		where 
		Grading_Settings is not null and
		Grading_Settings <> '' and
		ISJSON(Grading_Settings) > 0 and
		ISNULL(maxPoint,'') <> '' and Assignment_Id = @assignmentId
	)

	CREATE TABLE #tblAssignmentUserScores
	(
		User_Id int,
		Total_Score decimal(18,2),
		User_Score decimal(18,2),
		Participant_Status int
	)

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	User_Id as User_Id,
	@totalGrading as Total_Score,
	Avg_Score as User_Score,
	CASE WHEN Avg_Score IS NOT NULL THEN 4 ELSE Participant_Status END as Participant_Status
	from Assignment_Scores_View where Activity_Id =  @assignmentId

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	UserId as User_Id,
	@totalGrading as Total_Score,
	NULL as User_Score,
	0 as Participant_Status
	FROM #tblUserIds 
	left join #tblAssignmentUserScores ON #tblUserIds.UserId = #tblAssignmentUserScores.User_Id
	WHERE #tblAssignmentUserScores.User_Id IS NULL

	DECLARE @filterQuery NVARCHAR(MAX) = '';
	IF @viewType = 10
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores)
	End
	ELSE 
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores where Participant_Status =  @viewType)
		SET @filterQuery = ' where Participant_Status = '+cast(@viewType as varchar(10))+' '
	END

	DECLARE @aliasForUserFullName NVARCHAR(100) = case when @isReport = 1 then '[User Name]' else '[User Full Name]' end
	DECLARE @aliasForUserName NVARCHAR(100) = case when @isReport = 1 then '[User Id]' else '[User Name]' end

	SET @Query = 
	N'	
	select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as '+@aliasForUserFullName+',
	participantUser.User_Name as '+@aliasForUserName+',
	'+case when @isReport = 0
	then
	'participantUser.User_Id,'
	else  '' end +'
	participantUser.Email as [User Email],
	Total_Score as [Total Score],
	case when Participant_Status = 3 then 0 else User_Score end as [User Score],
	case when Participant_Status = 0 then
	''Not Started''
	when Participant_Status = 1 then
	''In Progress''
	when Participant_Status = 3 then
	''Submitted and Not Graded''
	when Participant_Status = 4 then
	''Submitted and Graded'' else
		null
	end as [Participant Status],
	Module_Audiences.Published_On as [Enrolled On],
	case when Participant_Status != 0 then
	(
		SELECT MIN(Start_Time) from Learner_Activity_Analytics where Activity_Id = '+ (cast(@assignmentId as varchar(10))) +' and USER_ID = #tblAssignmentUserScores.User_Id
	)else
		null
	end as [Started On],
	Learner_Activity_Completion.Completed_On as [Completed On],
	'+ @ColumnName + '
	from #tblAssignmentUserScores 
	LEFT JOIN Module_Audiences on #tblAssignmentUserScores.User_Id = Module_Audiences.User_Id and Module_Audiences.Module_ID = '+ (cast( @moduleId as varchar(10))) +'
	LEFT JOIN Learner_Activity_Completion on #tblAssignmentUserScores.User_Id = Learner_Activity_Completion.User_Id and Learner_Activity_Completion.Activity_Id = '+ (cast(@assignmentId as varchar(10))) +'
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = #tblAssignmentUserScores.User_Id
	'+@filterQuery + case when @isPaginated = 1
	then
	'
	order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
	OFFSET '+cast(@offSet as varchar(20))+' ROWS 
	FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
	'
	else '	order by participantUser.First_Name + '' '' + participantUser.Last_Name' end
	+
	''
	EXEC(@Query)

END


GO



SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO




CREATE OR ALTER       PROCEDURE [dbo].[GetAssignmentAnalyticsByUser]
	@assignmentId INT,
	@adminUserId INT,
	@isUserSpecificDetails BIT = 0,
	@learnerUserId INT = 0,
	@isQuestionView BIT = 0
AS
BEGIN


	DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = @assignmentId);
	DECLARE @moduleAuthor INT = (SELECT TOP 1 Module_Author FROM Modules
								WHERE Module_ID = @moduleId);
	DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
								FROM Assignments WHERE Assignment_Id  = @assignmentId 
								AND Grading_Settings IS NOT NULL AND LEN(Grading_Settings) > 0);
	DECLARE @totalGrading  decimal(18,2);
	DECLARE @totalActivityUserScore decimal(18,2);
	DECLARE @UdfColumnName AS NVARCHAR(MAX);
	DECLARE @Query AS NVARCHAR(MAX)


	CREATE TABLE #tblUserIds ( UserId INT )  
	INSERT INTO #tblUserIds  
	SELECT User_Id FROM Module_Audiences WHERE Module_ID = @moduleId
	and User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))  
  
	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)  
	BEGIN  
		INSERT INTO #tblUserIds  
		SELECT User_Id FROM Module_Audiences  
		WHERE Module_Id = @moduleId;
	END
  
    DECLARE @EvaluatorId INT = @moduleAuthor;
	DECLARE @EvaluatorsJson NVARCHAR(MAX) = (
		SELECT JSON_QUERY(Activity_Meta_Information, '$.evaluators') FROM Activities
		WHERE Activity_Meta_Information IS NOT NULL AND LEN(Activity_Meta_Information) > 1 
		AND Activity_ID = @assignmentId
	);
	IF (@EvaluatorsJson IS NOT NULL AND
		EXISTS (SELECT value from OPENJSON(@EvaluatorsJson) WHERE value = @adminUserId))
	BEGIN
		SET @EvaluatorId = @adminUserId;
	END

	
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
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
	) as sourcetable
	PIVOT 
	(
	MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable
	'
	EXEC(@Query)


	SET @totalGrading = 
	(
		select SUM(cast(ROUND(maxPoint,2) as decimal(18,2))) from Assignments 
		CROSS APPLY
		OPENJSON(Grading_Settings,'$.grades')
		WITH
		(
			maxPoint VARCHAR(10) '$.maxPoint'
		)
		where 
		Grading_Settings is not null and
		Grading_Settings <> '' and
		ISJSON(Grading_Settings) > 0 and
		ISNULL(maxPoint,'') <> '' and Assignment_Id = @assignmentId
	)

	CREATE TABLE #tblActivityUserScore
	(
		user_id int,
		user_Score decimal(18,2)
	)

	INSERT INTO #tblActivityUserScore
	select Question_User_Responses.User_Id,SUM(cast(ROUND(averageGrade,2) as decimal(18,2)))
	from Question_User_Responses
		CROSS APPLY
		OPENJSON(User_Response_Metadata,'$')
		WITH
		(
			averageGrade VARCHAR(10) '$.averageGrade'
		)
		where 
		User_Response_Metadata is not null and
		User_Response_Metadata <> '' and
		ISJSON(User_Response_Metadata) > 0 and
		ISNULL(averageGrade,'') <> '' and Question_Id in (select Question_Id from Question_Collection where Question_Context_Id = @assignmentId)
		Group by Question_User_Responses.User_Id


	CREATE  TABLE #tblQuestionIds
	(
		ID INT IDENTITY(1, 1) primary key ,
		Question_Id int,
		Question_Definition NVARCHAR(MAX),
		Attachment_Count int
	)
	INSERT INTO #tblQuestionIds
	select Question_Id,
	(	select 
			cast(STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'') as NVARCHAR(MAX)), ' ') as nvarchar(MAX))
			from OPENJSON(Question_Definition, '$.blocks') as Questions
	) as Question_Definition,
	(select count(1) from File_Attachments where Attachment_Context_Id = Question_Id and Attachment_Context_Type = 3) as Attachment_Count
	from Question_Collection where Question_Context_Id = @assignmentId
	CREATE  TABLE #tblQuestionMaxScores
	(
		ID INT IDENTITY(1, 1) primary key ,
		score decimal(18,2)
	)
	INSERT INTO #tblQuestionMaxScores
	select maxPoint from Assignments 
		CROSS APPLY
		OPENJSON(Grading_Settings,'$.grades')
		WITH
		(
			maxPoint VARCHAR(10) '$.maxPoint'
		)
		where 
		Grading_Settings is not null and
		Grading_Settings <> '' and
		ISJSON(Grading_Settings) > 0 and
		ISNULL(maxPoint,'') <> '' and Assignment_Id = @assignmentId


		CREATE TABLE #tblQuestionDetails
		(
			Question_Id int,
			Question_Definition NVARCHAR(MAX),
			score decimal(18,2),
			Attachment_Count int
		)
		INSERT INTO #tblQuestionDetails
		SELECT a.Question_Id,a.Question_Definition,b.score,a.Attachment_Count
		from #tblQuestionIds  a
		INNER JOIN #tblQuestionMaxScores b ON a.ID = b.ID


	CREATE TABLE #tblAssignmentGradingStatus  
	(  
		Assignment_Id INT,  
		Participant_User_Id INT,
		Participant_Status INT,
		GradedByUserId INT,
		User_Score decimal(18,2) NULL,
		Comment NVARCHAR(MAX),
		Question_Id INT,
		User_Response NVARCHAR(MAX)
	)

	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		Comment as Comment,
		qsr.Question_Id as Question_Id,
		(
			select 
			cast(STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'') as NVARCHAR(MAX)), ' ') as nvarchar(MAX))
			from OPENJSON(ISNULL(NULLIF(qsr.User_Response,''),'{"blocks":null}'), '$.blocks') as userResponse
		) AS User_Response
	FROM Assignment_Participants as asp
	left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
	inner join Question_User_Responses as qsr on qc.Question_Id = qsr.Question_Id and qsr.User_Id = asp.Participant_User_Id

	CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'{"grade":null,"comment":null,"gradedByUserId":0}'), '$') 
	WITH (
		UserScore decimal(18,2) '$.grade',
		Comment nvarchar(max) '$.comment',
		GradedByUserId int '$.gradedByUserId'
	)
	WHERE asp.Assignment_Id = @assignmentId 
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId,Comment,qsr.Question_Id,qc.Question_Definition,qsr.User_Response
	-- Inserting all graded info for additional evaluators
	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		Comment as Comment,
		qsr.Question_Id as Question_Id,
		(
			select 
			cast(STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'') as NVARCHAR(MAX)), ' ') as nvarchar(MAX))
			from OPENJSON(ISNULL(NULLIF(qsr.User_Response,''),'{"blocks":null}'), '$.blocks') as userResponse
		) AS User_Response
	FROM Assignment_Participants as asp
	left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
	inner join Question_User_Responses as qsr on qc.Question_Id = qsr.Question_Id and qsr.User_Id = asp.Participant_User_Id
	CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'[{"grade":null,"comment":null,"gradedByUserId":0}]'), '$.additionalEvaluations') 
	WITH (
		UserScore decimal(18,2) '$.grade',
		Comment nvarchar(max) '$.comment',
		GradedByUserId int '$.gradedByUserId'
	)
	WHERE asp.Assignment_Id = @assignmentId 
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId,Comment,qsr.Question_Id,qc.Question_Definition,qsr.User_Response



	CREATE TABLE #tblAssignmentRubricGrades  
	(  
		Participant_User_Id INT,
		Question_Id INT,
		Rubric_Id INT,
		Rubric_Definition nvarchar(max),
		Rubric_User_Score decimal(18,2) NULL,
		Graded_By_Id INT,
		Rubric_Target_Score decimal(18,2),
		Rubric_Weightage int 

	)

	INSERT INTO #tblAssignmentRubricGrades	
	select 
	x.User_Id,
	Assignment_Rubrics.Question_Id,
	Assignment_Rubrics.Rubric_Id,
	Assignment_Rubrics.Rubric_Definition,
	x.Score,
	x.GradedByUserId,
	Assignment_Rubrics.Target_Score,
	Assignment_Rubrics.Weightage
	 from 
	(
	select User_Id,Question_Id,RubricId,Score,JSON_VALUE(qsr.User_Response_MetaData, '$.gradedByUserId') AS GradedByUserId from Question_User_Responses qsr
		CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'[{"rubricId":0,"score":0,"gradedByUserId":0}]'), '$."usersRubricGrades"') 
		WITH (
			RubricId int '$.rubricId',
			Score decimal(18,2) '$.score',
			Weightage int '$.weightage'
		) 
		where Question_Id in (select Question_Id from Question_Collection where Question_Context_Id = @assignmentId)
		UNION
		select User_Id,Question_Id,RubricId,Score,GradedByUserId from Question_User_Responses qsr
		CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'[{"gradedByUserId":0,"usersRubricGrades":[]}]'), '$.additionalEvaluations') 
		WITH (
			GradedByUserId int '$.gradedByUserId',
			usersRubricGrades nvarchar(max) '$.usersRubricGrades' as json
		) 
		CROSS APPLY OPENJSON(ISNULL(NULLIF(usersRubricGrades,''),'[{"rubricId":0,"score":0,"gradedByUserId":0}]'), '$') 
		WITH (
			RubricId int '$.rubricId',
			Score decimal(18,2) '$.score',
			Weightage int '$.weightage'
		) 
		where Question_Id in (select Question_Id from Question_Collection where Question_Context_Id = @assignmentId) ) as x
		INNER JOIN Assignment_Rubrics on x.RubricId = Assignment_Rubrics.Rubric_Id	

	IF @isUserSpecificDetails = 1
	BEGIN
	
	CREATE TABLE #tblLearnerAttachmentCount
	  (
		Question_Id INT,
		Attachment_Count INT
	  )
	  INSERT INTO #tblLearnerAttachmentCount
		SELECT 
		Question_Id as  Question_Id,
		(select count(1) from File_Attachments where Attachment_Context_Id = Question_Id and Attachment_Context_Type = 4 and Uploaded_By = @learnerUserId) as Attachment_Count
		FROM #tblQuestionDetails


SET @Query = 
N'	
	Select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as [user_fullName],
	participantUser.User_Name as [user_name],
	participantUser.User_Id as user_id,
	participantUser.Email,
	gradeUser.First_Name +'' '' + gradeUser.Last_Name as graded_by,
	gradeUser.User_Id as graded_by_id,
	tgs.Comment,
	'+ (cast(@totalGrading as varchar(10))) +' as [activity_total_score],
	cast(taus.user_Score as varchar(10)) as [activity_user_score],
	tqd.question_id,
	tqd.Question_Definition as Question,
	tqd.Attachment_Count as attachment_count,
	tgs.User_Response as Answer,
	tac.Attachment_Count as learner_response_attachment,
	cast(tqd.score as varchar(10)) as [question_total_score],
	cast(tgs.User_Score as varchar(10)) as [question_user_score],
	targ.rubric_id,
	targ.Rubric_Definition as [rubric_element],
	cast(targ.Rubric_Target_Score as varchar(10)) as [rubric_target_score],
	cast(targ.Rubric_Weightage as varchar(10)) as [rubric_weightage],
	cast(targ.Rubric_User_Score as varchar(10)) as [rubric_user_score],
	'+ @ColumnName + '
	from #tblAssignmentGradingStatus as tgs
	LEFT JOIN #tblAssignmentRubricGrades as targ on tgs.Participant_User_Id = targ.Participant_User_Id and tgs.Question_Id = targ.Question_Id and tgs.GradedByUserId = targ.Graded_By_Id
	INNER JOIN Users as gradeUser on gradeUser.User_Id = tgs.GradedByUserId
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tgs.Participant_User_Id
	INNER JOIN #tblActivityUserScore as taus on taus.user_id = tgs.Participant_User_Id
	LEFT  JOIN #tblLearnerAttachmentCount as tac on tac.Question_Id = tqd.Question_Id
	WHERE tgs.Participant_User_Id = '+(cast(@learnerUserId as varchar(10)))
	
	EXEC(@Query)
	
	END

	ELSE IF @isQuestionView = 1
	BEGIN
	Select 
	participantUser.User_Id as user_id,
	gradeUser.User_Id as graded_by_id,
	@totalGrading as [activity_total_score],
	taus.user_Score as [activity_user_score],
	tqd.question_id,
	tqd.Question_Definition as Question,
	tgs.User_Response as Answer,
	tqd.score as [question_total_score],
	tgs.User_Score  as [question_user_score],
	targ.rubric_id,
	targ.Rubric_Definition as [rubric_element],
	targ.Rubric_Target_Score as [rubric_target_score],
	targ.Rubric_Weightage as [rubric_weightage],
	targ.Rubric_User_Score  as [rubric_user_score]
	from #tblAssignmentGradingStatus as tgs
	LEFT JOIN #tblAssignmentRubricGrades as targ on tgs.Participant_User_Id = targ.Participant_User_Id and tgs.Question_Id = targ.Question_Id and tgs.GradedByUserId = targ.Graded_By_Id
	INNER JOIN Users as gradeUser on gradeUser.User_Id = tgs.GradedByUserId
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tgs.Participant_User_Id
	INNER JOIN #tblActivityUserScore as taus on taus.user_id = tgs.Participant_User_Id
	END
	ELSE 
	BEGIN

		CREATE TABLE #tblAssignmentParticipantSNotStarted
		(
			User_Id int
		)
		INSERT INTO #tblAssignmentParticipantSNotStarted
		EXEC GetAssignmentParticipantIdsForStatus @assignmentId,@adminUserId,0,0,100000

		CREATE TABLE #tblAssignmentParticipantSInProgress
		(
			User_Id int
		)
		INSERT INTO #tblAssignmentParticipantSInProgress
		EXEC GetAssignmentParticipantIdsForStatus @assignmentId,@adminUserId,1,0,100000

		CREATE TABLE #tblAssignmentParticipantsSubmittedNotGraded
		(
			User_Id int
		)
		INSERT INTO #tblAssignmentParticipantsSubmittedNotGraded
		EXEC GetAssignmentParticipantIdsForStatus @assignmentId,@adminUserId,3,0,100000

SET @Query = 
N'	
	Select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as [User Name],
	participantUser.User_Name as [User Id],
	participantUser.Email as [User Email],
	''Submitted'' as [Status],
	gradeUser.First_Name +'' '' + gradeUser.Last_Name as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	cast(taus.user_Score as varchar(10)) as [Activity User Score],
	tqd.Question_Definition as Question,
	tgs.User_Response as Answer,
	cast(tqd.score as varchar(10)) as [Question Total Score],
	cast(tgs.User_Score as varchar(10)) as [Question User Score],
	targ.Rubric_Definition as [Rubric element],
	cast(targ.Rubric_Target_Score as varchar(10)) as [Rubric Target Score],
	cast(targ.Rubric_Weightage as varchar(10)) as [Rubric Weightage],
	cast(targ.Rubric_User_Score as varchar(10)) as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentGradingStatus as tgs
	LEFT JOIN #tblAssignmentRubricGrades as targ on tgs.Participant_User_Id = targ.Participant_User_Id and tgs.Question_Id = targ.Question_Id and tgs.GradedByUserId = targ.Graded_By_Id
	INNER JOIN Users as gradeUser on gradeUser.User_Id = tgs.GradedByUserId
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tgs.Participant_User_Id
	INNER JOIN #tblActivityUserScore as taus on taus.user_id = tgs.Participant_User_Id
	UNION
	Select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as [User Name],
	participantUser.User_Name as [User Id],
	participantUser.Email as [User Email],
	''Not Started'' as [Status],
	''NA'' as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	''NA'' as [Activity User Score],
	''NA'' as Question,
	''NA'' as Answer,
	''NA'' as [Question Total Score],
	''NA'' as [Question User Score],
	''NA'' as [Rubric element],
	''NA'' as [Rubric Target Score],
	''NA'' as [Rubric Weightage],
	''NA'' as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentParticipantSNotStarted as tapns
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tapns.User_Id
	UNION
	Select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as [User Name],
	participantUser.User_Name as [User Id],
	participantUser.Email as [User Email],
	''In Progress'' as [Status],
	''NA'' as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	''NA'' as [Activity User Score],
	''NA'' as Question,
	''NA'' as Answer,
	''NA'' as [Question Total Score],
	''NA'' as [Question User Score],
	''NA'' as [Rubric element],
	''NA'' as [Rubric Target Score],
	''NA'' as [Rubric Weightage],
	''NA'' as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentParticipantSInProgress as tapip
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tapip.User_Id
	UNION
	Select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as [User Name],
	participantUser.User_Name as [User Id],
	participantUser.Email as [User Email],
	''Submitted & Not Gradaed'' as [Status],
	''NA'' as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	''NA'' as [Activity User Score],
	tqd.Question_Definition as Question,
	tgs.User_Response as Answer,
	''NA'' as [Question Total Score],
	''NA'' as [Question User Score],
	''NA'' as [Rubric element],
	''NA'' as [Rubric Target Score],
	''NA'' as [Rubric Weightage],
	''NA'' as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentParticipantsSubmittedNotGraded as tapsng
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tapsng.User_Id
	INNER JOIN #tblAssignmentGradingStatus as tgs ON tapsng.User_Id = tgs.Participant_User_Id
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	'
	EXEC(@Query)
	END

END


GO





CREATE OR ALTER   PROCEDURE [dbo].[GetLearnerModuleAnalytics]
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
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150)
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates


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

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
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

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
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


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId





IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			case when ' + cast(ISNULL(@isReport,0) as varchar(1)) + ' = 0 then REPLACE(Manager_Type_Name,'' '',''_'') else Manager_Type_Name end as Manager_Type_Name,		
			(
				select (First_Name + '' '' + Last_Name) from Users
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
		) as PivotTable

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
'+IIF(@journeyId IS NULL, 'case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ',','')
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Completion_Percentage/Module_Est_Time) * 100 as int)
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
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Latest_Activity_On,Completed_On) else Latest_Activity_On end as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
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
	Batch_End_Date,
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date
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
	inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id 
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
	(
		select
		COUNT
		(
			DISTINCT
			(
				case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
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
			',case when COUNT(case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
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
	'OUTER APPLY
	(
		select
		MIN(Start_Time) as Started_On,
		MAX(Start_Time) as Latest_Activity_On
		from Module_Activities_Mapping
		INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
		where Module_Id = Modules.Module_Id
	) learnerActivityAnalytics 
	'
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
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')

SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
inner join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
' + case when @fetchAssesmentDetail = 1 then
'OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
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
	',case when COUNT(case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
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
+ 
'OUTER APPLY
(
	select
	MIN(Start_Time) as Started_On,
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Modules.Module_Id
) learnerActivityAnalytics 
'





set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)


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

DROP TABLE IF EXISTS #tblUserSessionDetails
DROP TABLE IF EXISTS #tblUserIds
DROP TABLE IF EXISTS #tblFilteredUserIds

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
exec FilterUserIds null,@managerId,@managerTypeId,null,null,@adminUserId,null,null,null,null,null,null,null,null,@searchText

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
			inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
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
			inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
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
		inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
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
	inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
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


CREATE OR ALTER PROCEDURE [dbo].[GetOrganisationReportByModules]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@skillId INT,
	@isComplete INT = null,
	@isParticipation INT = null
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
User_Id,
Completion_Percentage,
Is_Complete
from Module_Audiences where User_Id in
(
	select User_Id from #cteUserManager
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
	(Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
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
		Activity_Type_Id IN (3)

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
exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,null,null,null,null,null,null,null,null,null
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
select Participant_User_Id from Quiz_Participants where Quiz_ID = ' + cast(@quizId as varchar(20)) + ' and Participant_Status = 2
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



SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER    PROCEDURE [dbo].[UpdateParticipantQuestionResponses]
		@participantQuizResponses NVARCHAR(MAX),
		@userId int,
		@quizId int
AS

BEGIN

CREATE TABLE #participantAnswers
(
QuizId INT,
ParticipantUserId int,
QuestionNo int,
ParticipantAnswerData NVARCHAR(MAX),
IsCorrect bit
)

insert into #participantAnswers
(QuizId,ParticipantUserId,QuestionNo,ParticipantAnswerData,IsCorrect)
SELECT 
@quizId,
@userId,
CAST(QuestionNo AS INT),
ParticipantAnswerData,
case when LOWER(IsCorrect) = 'true' then 1 ELSE 0 END
FROM OPENJSON (@participantQuizResponses)
WITH 
(
    [QuestionNo] NVARCHAR(20)  '$.questionNo',
    [ParticipantAnswerData] NVARCHAR(MAX) '$.participantAnswerData' AS JSON, 
    [IsCorrect] NVARCHAR(20) '$.isCorrect'
)

declare @participantUserId int
declare @questionNo int
declare @participantAnswerData NVARCHAR(MAX)
declare @isCorrect bit

DECLARE participantCursor CURSOR FOR select ParticipantUserId,QuestionNo,ParticipantAnswerData,IsCorrect from #participantAnswers

OPEN participantCursor;

FETCH NEXT FROM participantCursor INTO @participantUserId,@questionNo,@participantAnswerData,@isCorrect

WHILE @@FETCH_STATUS = 0  
BEGIN
	IF EXISTS
	(
		select 1 from Quiz_Participant_Answers where Quiz_Id = @quizId and Participant_User_Id = @participantUserId and Question_No = @questionNo
	)
	BEGIN
		UPDATE Quiz_Participant_Answers SET Participant_Answer_Data = @participantAnswerData,Is_Correct = @isCorrect,Updated_On = GETUTCDATE() WHERE Quiz_Id = @quizId and Participant_User_Id = @participantUserId and Question_No = @questionNo
	END
	ELSE
	BEGIN
		INSERT into Quiz_Participant_Answers(Quiz_Id,Participant_User_Id,Question_No,Participant_Answer_Data,Is_Correct,Updated_On,Participant_Answer) 
		VALUES (@quizId,@participantUserId,@questionNo,@participantAnswerData,@isCorrect,GETUTCDATE(),0);
	END
    FETCH NEXT FROM participantCursor INTO @participantUserId,@questionNo,@participantAnswerData,@isCorrect
END;

CLOSE participantCursor;
DEALLOCATE participantCursor;

END
GO



