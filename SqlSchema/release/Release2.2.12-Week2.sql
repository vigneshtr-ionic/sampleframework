IF COL_LENGTH('Modules', 'Provider_Meeting_Id') IS NULL
BEGIN
   ALTER TABLE Modules ADD Provider_Meeting_Id NVARCHAR(100);
END

GO

IF COL_LENGTH('Modules_DELETED', 'Provider_Meeting_Id') IS NULL
BEGIN
   ALTER TABLE Modules_DELETED ADD Provider_Meeting_Id NVARCHAR(100);
END

GO

declare @liveEnabled BIT
SET @liveEnabled = (select cast(JSON_VALUE(Setting_Value,'$.liveModuleConfig.enabled') as bit) from Application_Settings where Setting_Id = 44)

IF @liveEnabled = 1
BEGIN
	IF NOT EXISTS (select 1 from MOOC_Partners where Partner_Id = 50000)
	BEGIN
		insert into MOOC_Partners
		(
			Partner_Id,
			Partner_Name,
			Meta_Data
		)
		values
		(
			50000,
			'Disprz Live',
			''
		)
	END
END

--IF NOT EXISTS (select 1 from MOOC_Partners where Partner_Id = 50001)
--BEGIN
--	insert into MOOC_Partners
--	(
--		Partner_Id,
--		Partner_Name,
--		Meta_Data
--	)
--	values
--	(
--		50001,
--		'Zoom',
--		'{"apiKey":"-pH16nmnTbW8TZfjy4ervg","apiSecret":"7kPJ4vZuqCe83gNxunNgD1LYPKU4l4cxNGPL","imageUrl":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/ModuleCourseTypes/zoom-logo.png"}'
--	)
--END

GO




update Application_Settings set setting_value = JSON_MODIFY(setting_value,'$."webEntitlements"."isBuzzEnabled"',Cast(1 as bit)) where Setting_Id = 33
GO



UPDATE File_Attachments SET Is_Downloadable = 1 WHERE Attachment_Context_Type = 4 AND Is_Downloadable = 0
GO








-- Add a 'averageGrade' property set to value of 'grade' property
UPDATE     Question_User_Responses
SET		   User_Response_MetaData = 
			JSON_MODIFY(
				JSON_MODIFY(User_Response_MetaData, '$.averageGrade', 0), 
				'strict $.averageGrade', 
				JSON_VALUE(R.User_Response_MetaData, '$.grade')
			)
FROM	   Question_User_Responses R
INNER JOIN Question_Collection Q ON R.Question_Id = Q.Question_Id 
WHERE	   Q.Question_Context_Type = 2  
AND		   R.User_Response_MetaData IS NOT NULL AND LEN(R.User_Response_MetaData) > 0
AND        ISJSON(R.User_Response_MetaData) = 1
AND		   JSON_VALUE(R.User_Response_MetaData, '$.averageGrade') IS NULL

GO

-- Add an 'allComments' property and set to value of 'comments' property
UPDATE     Question_User_Responses
SET		   User_Response_MetaData = 
			JSON_MODIFY(
				JSON_MODIFY(User_Response_MetaData, '$.allComments', ''), 
				'strict $.allComments', 
				JSON_VALUE(R.User_Response_MetaData, '$.comment')
			)
FROM	   Question_User_Responses R
INNER JOIN Question_Collection Q ON R.Question_Id = Q.Question_Id 
WHERE	   Q.Question_Context_Type = 2  
AND		   R.User_Response_MetaData IS NOT NULL AND LEN(R.User_Response_MetaData) > 0
AND        ISJSON(R.User_Response_MetaData) = 1
AND		   JSON_VALUE(R.User_Response_MetaData, '$.allComments') IS NULL

GO

-- Add a 'gradedByUserId' property and set to value of module author
UPDATE     Question_User_Responses
SET		   User_Response_MetaData = 
			JSON_MODIFY(
				User_Response_MetaData, 
				'$.gradedByUserId', 
				M.Module_Author
			)
FROM	   Question_User_Responses R
INNER JOIN Question_Collection Q ON R.Question_Id = Q.Question_Id 
INNER JOIN Activities ACT ON ACT.Activity_ID = Q.Question_Context_Id
INNER JOIN Module_Activities_Mapping MAM ON MAM.Activity_ID = ACT.Activity_ID
INNER JOIN Modules M ON M.Module_ID = MAM.Module_ID
WHERE	   Q.Question_Context_Type = 2   -- ASSN QUESTION
AND        ACT.Activity_Type_ID = 2      -- ASSN
AND		   R.User_Response_MetaData IS NOT NULL AND LEN(R.User_Response_MetaData) > 0
AND        ISJSON(R.User_Response_MetaData) = 1
AND		   JSON_VALUE(R.User_Response_MetaData, '$.gradedByUserId') IS NULL

GO


IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 60)
BEGIN
INSERT INTO Constants_Email_Types VALUES(60,'When a {term_skillmaster_1} is invited to evaluate a Subjective Assessment',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/AssignmentGradingInvite.html',
'trainerName,assignmentName,selfpacedModuleName,courseTypeName,dueDate,moduleDescription',
'Your invite to evaluate the subjective assessment - {{assignmentName}}',
'Dear {{trainerName}},<br/><br/>You have been invited to evaluate the subjective assessment <b>{{assignmentName}}</b> under the {{courseTypeName}} <b>{{selfpacedModuleName}}.</b> You will be notified as and when learners submit their responses to this assessment.</b>',
'Happy learning and collaboration with Disprz!<br /><br />The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Subjective Assessments","categoryOrder":7}',
'{"Email_Type_Description":{"bh-ind":"bh-ind - Your invite to evaluate the subjective assessment - {{assignmentName}}","th":"th - Your invite to evaluate the subjective assessment - {{assignmentName}}"}}'
)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 61)
BEGIN
INSERT INTO Constants_Email_Types VALUES(61,'Notifying evaluators when a {term_learner_1} submits his/her response for a Subjective Assessment',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/AssignmentResponseReceived.html',
'trainerName,learnerName,assignmentName,selfpacedModuleName,courseTypeName,dueDate,moduleDescription',
'New submission on subjective assessment - {{assignmentName}}',
'Dear {{trainerName}},<br/><br/>A new response has been received on the subjective assessment <b>{{assignmentName}}</b> under the {{courseTypeName}} <b>{{selfpacedModuleName}}</b> from <b>{{learnerName}}</b>.<br /><br />Please click on the button below to provide your assessment on this submission.',
'Happy learning and collaboration with Disprz!<br /><br />The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Subjective Assessments","categoryOrder":7}',
'{"Email_Type_Description":{"bh-ind":"bh-ind - New submission on subjective assessment - {{assignmentName}}","th":"th - New submission on subjective assessment - {{assignmentName}}"}}'
)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 62)
BEGIN
INSERT INTO Constants_Email_Types VALUES(62,'Notifying a {term_learner_1} when a {term_skillmaster_1} evaluate his/her response to a Subjective Assessment',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/AssignmentGradeReceived.html',
'learnerName,assignmentName,selfpacedModuleName,courseTypeName,trainersTerminology,dueDate,moduleDescription',
'New evaluation received on subjective assessment - {{assignmentName}}',
'Dear {{learnerName}},<br/><br/>You have received a grade / evaluation on your submission for the subjective assessment <b>{{assignmentName}}</b> under the {{courseTypeName}} <b>{{selfpacedModuleName}}</b> from one of the {{trainersTerminology}}.<br/><br/>Please click on the button below to check the feedback received.',
'Happy learning and collaboration with Disprz!<br /><br />The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Subjective Assessments","categoryOrder":7}',
'{"Email_Type_Description":{"bh-ind":"bh-ind - New evaluation received on subjective assessment - {{assignmentName}}","th":"th - New evaluation received on subjective assessment - {{assignmentName}}"}}'
)
END
GO


IF EXISTS
(
	select [type],templateId from
	Application_Settings 
	CROSS APPLY 
	(
		select [type],templateId
		from
		OPENJSON(Setting_Value,'$.smsProviderConfiguration.providerConfig.messageTemplates')
		WITH 
		(
		[type] varchar(2000) '$.type',
		templateId varchar(2000) '$.templateId'
		)
	)a
	where Setting_Id = 42 and [type] = 'MODULE_REMINDER' and templateId = '5efadf1ad6fc0502551f3422'
)
BEGIN
	IF NOT EXISTS
	(
		select [type],templateId from
		Application_Settings 
		CROSS APPLY 
		(
			select [type],templateId
			from
			OPENJSON(Setting_Value,'$.smsProviderConfiguration.providerConfig.messageTemplates')
			WITH 
			(
			[type] varchar(2000) '$.type',
			templateId varchar(2000) '$.templateId'
			)
		)a
		where Setting_Id = 42 and [type] = 'LIVE_MODULE_SCHEDULED_FOR_PRESENTER' and templateId = '5f3a61d4d6fc057ca6222ad2'
	)
	BEGIN
		update Application_Settings
		set 
		Setting_Value = JSON_MODIFY(Setting_Value,'append $.smsProviderConfiguration.providerConfig.messageTemplates',
							JSON_QUERY('{"type":"LIVE_MODULE_SCHEDULED_FOR_PRESENTER","templateId":"5f3a61d4d6fc057ca6222ad2"}'))
		where Setting_Id = 42
	END

	IF NOT EXISTS
	(
		select [type],templateId from
		Application_Settings 
		CROSS APPLY 
		(
			select [type],templateId
			from
			OPENJSON(Setting_Value,'$.smsProviderConfiguration.providerConfig.messageTemplates')
			WITH 
			(
			[type] varchar(2000) '$.type',
			templateId varchar(2000) '$.templateId'
			)
		)a
		where Setting_Id = 42 and [type] = 'LIVE_MODULE_SCHEDULED_FOR_ATTENDEE' and templateId = '5f3a6295d6fc0539127bb9bb'
	)
	BEGIN
		update Application_Settings
		set 
		Setting_Value = JSON_MODIFY(Setting_Value,'append $.smsProviderConfiguration.providerConfig.messageTemplates',
							JSON_QUERY('{"type":"LIVE_MODULE_SCHEDULED_FOR_ATTENDEE","templateId":"5f3a6295d6fc0539127bb9bb"}'))
		where Setting_Id = 42
	END

	IF NOT EXISTS
	(
		select [type],templateId from
		Application_Settings 
		CROSS APPLY 
		(
			select [type],templateId
			from
			OPENJSON(Setting_Value,'$.smsProviderConfiguration.providerConfig.messageTemplates')
			WITH 
			(
			[type] varchar(2000) '$.type',
			templateId varchar(2000) '$.templateId'
			)
		)a
		where Setting_Id = 42 and [type] = 'LIVE_MODULE_REMOVED_FOR_PRESENTER' and templateId = '5f3a6322d6fc055f3610912a'
	)
	BEGIN
		update Application_Settings
		set 
		Setting_Value = JSON_MODIFY(Setting_Value,'append $.smsProviderConfiguration.providerConfig.messageTemplates',
							JSON_QUERY('{"type":"LIVE_MODULE_REMOVED_FOR_PRESENTER","templateId":"5f3a6322d6fc055f3610912a"}'))
		where Setting_Id = 42
	END

	IF NOT EXISTS
	(
		select [type],templateId from
		Application_Settings 
		CROSS APPLY 
		(
			select [type],templateId
			from
			OPENJSON(Setting_Value,'$.smsProviderConfiguration.providerConfig.messageTemplates')
			WITH 
			(
			[type] varchar(2000) '$.type',
			templateId varchar(2000) '$.templateId'
			)
		)a
		where Setting_Id = 42 and [type] = 'LIVE_MODULE_REMOVED_FOR_ATTENDEE' and templateId = '5f3a637cd6fc056f515fc299'
	)
	BEGIN
		update Application_Settings
		set 
		Setting_Value = JSON_MODIFY(Setting_Value,'append $.smsProviderConfiguration.providerConfig.messageTemplates',
							JSON_QUERY('{"type":"LIVE_MODULE_REMOVED_FOR_ATTENDEE","templateId":"5f3a637cd6fc056f515fc299"}'))
		where Setting_Id = 42
	END
END

GO


-- Adding new messageTemplates setting for SMSProviderConfig under System Settings JSON - Setting 42
IF NOT EXISTS
(
		select [type],templateId from Application_Settings 
		CROSS APPLY 
		(
			select [type],templateId
			from OPENJSON(Setting_Value,'$.smsProviderConfiguration.providerConfig.messageTemplates')
			WITH 
			(
			[type] varchar(2000) '$.type',
			templateId varchar(2000) '$.templateId'
			)
		)temp
		where Setting_Id = 42 and [type] = 'FORGOT_USERNAME' and templateId = '5f4bacbed6fc057e243f5353'
	)
	BEGIN
		update Application_Settings
		set 
		Setting_Value = JSON_MODIFY(Setting_Value,'append $.smsProviderConfiguration.providerConfig.messageTemplates',
							JSON_QUERY('{"type":"FORGOT_USERNAME","templateId":"5f4bacbed6fc057e243f5353"}'))
		where Setting_Id = 42
	END

	Go

IF NOT EXISTS
(
		select [type],templateId from Application_Settings 
		CROSS APPLY 
		(
			select [type],templateId from
			OPENJSON(Setting_Value,'$.smsProviderConfiguration.providerConfig.messageTemplates')
			WITH 
			(
			[type] varchar(2000) '$.type',
			templateId varchar(2000) '$.templateId'
			)
		)temp
		where Setting_Id = 42 and [type] = 'FORGOT_PASSWORD' and templateId = '5f4d0addd6fc053dc36c9f73'
	)
	BEGIN
		update Application_Settings
		set 
		Setting_Value = JSON_MODIFY(Setting_Value,'append $.smsProviderConfiguration.providerConfig.messageTemplates',
							JSON_QUERY('{"type":"FORGOT_PASSWORD","templateId":"5f4d0addd6fc053dc36c9f73"}'))
		where Setting_Id = 42
	END






-- Adding Welcome SMS with password reset link messageTemplates setting for SMSProviderConfig under System Settings JSON - Setting 42
IF NOT EXISTS
(
		select [type],templateId from Application_Settings 
		CROSS APPLY 
		(
			select [type],templateId
			from OPENJSON(Setting_Value,'$.smsProviderConfiguration.providerConfig.messageTemplates')
			WITH 
			(
			[type] varchar(2000) '$.type',
			templateId varchar(2000) '$.templateId'
			)
		)temp
		where Setting_Id = 42 and [type] = 'WELCOME_WITH_RESET_PASSWORD' and templateId = '5f560baa8260714ab45ea917'
	)
BEGIN
	update Application_Settings
	set 
	Setting_Value = JSON_MODIFY(Setting_Value,'append $.smsProviderConfiguration.providerConfig.messageTemplates',
						JSON_QUERY('{"type":"WELCOME_WITH_RESET_PASSWORD","templateId":"5f560baa8260714ab45ea917"}'))
	where Setting_Id = 42
END

Go


/****** Object:  StoredProcedure [dbo].[CheckUserBannedPeriod]    Script Date: 8/10/2020 10:54:10 AM ******/
/* CREATE OR ALTER PROCEDURE [dbo].[CheckUserBannedPeriod]
	 @userIds VARCHAR(MAX),	 
	 @userBannedPeriodJSON VARCHAR(MAX),
	 @startDate DATETIME,
	 @endDate DATETIME,
	 @batchId INT
AS
BEGIN
	

 CREATE TABLE #tblUserIds
(
	userId INT
);

CREATE TABLE #tblUserBannedDays
(
 userId INT,
 bannedPeriodInDays INT
);

INSERT INTO #tblUserBannedDays 
  Select JSON_VALUE(value,'$.userId') as userId,JSON_VALUE(value,'$.bannedPeriodInDays') as bannedPeriodInDays from OPENJSON(@userBannedPeriodJSON)

INSERT INTO #tblUserIds 
   SELECT value FROM string_split(@userIds,',');
DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)


SELECT @ColumnName= ISNULL(@ColumnName + ',','')
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

SET @Query = N'SELECT 
u.User_Id as [userId],
u.User_Name as [User Id], 
(u.First_Name + '+' '+' + u.Last_Name) as [User Name],
mb.Batch_Id as [Batch Id],
mb.Batch_Name as [Batch Name],
m.Module_Name as [Module Name],
mb.Batch_Start_Date as [Batch Start Date],
mb.Batch_End_Date as [Batch End Date],
DATEADD(day,(select top 1 bannedPeriodInDays from #tblUserBannedDays where userId = cmu.User_Id),mb.Batch_End_Date) as [Next available Date],
' +@columnName + '
from Classroom_Module_Users cmu
JOIN Module_Batches mb on cmu.Batch_Id = mb.Batch_Id
JOIN Modules m on mb.Module_Id = m.Module_Id
JOIN Users u on cmu.User_Id = u.User_Id
inner join UDF_Summary on u.User_Id = UDF_Summary.User_Id
WHERE (mb.Batch_Start_Date >= DATEADD(day,-(select top 1 bannedPeriodInDays from #tblUserBannedDays ubd where ubd.userId = cmu.User_Id),'''+ CAST(@startDate AS VARCHAR(20))  +''') AND mb.Batch_Start_Date <= DATEADD(day,(select top 1 bannedPeriodInDays from #tblUserBannedDays ubd where ubd.userId = cmu.User_Id), '''+ CAST(@startDate AS VARCHAR(20))  +''')) 
OR 
((mb.Batch_End_Date >= DATEADD(day,-(select top 1 bannedPeriodInDays from #tblUserBannedDays ubd where ubd.userId = cmu.User_Id),'''+ CAST(@endDate AS VARCHAR(20)) +''') AND mb.Batch_End_Date <= DATEADD(day,(select top 1 bannedPeriodInDays from #tblUserBannedDays ubd where ubd.userId = cmu.User_Id),'''+ CAST(@endDate AS VARCHAR(20)) +''')))';
PRINT @Query;
EXEC(@Query);

END */


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentParticipantIdsForStatus]
	@assignmentId INT,
	@adminUserId INT,
	@participantStatus INT,
	@offset INT,
	@fetchCount INT
AS

BEGIN

	--IF OBJECT_ID('tempdb..#tblAssignmentScores') IS NOT NULL  
	--    DROP TABLE #tblAssignmentScores  
	
	DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = @assignmentId);
	DECLARE @moduleAuthor INT = (SELECT TOP 1 Module_Author FROM Modules
								WHERE Module_ID = @moduleId);
	DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
								FROM Assignments WHERE Assignment_Id  = @assignmentId 
								AND Grading_Settings IS NOT NULL AND LEN(Grading_Settings) > 0);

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

	-- Create temp data set with who all graded the assignment
	CREATE TABLE #tblAssignmentGradingStatus  
	(  
		Assignment_Id INT,  
		Participant_User_Id INT,
		Participant_Status INT,
		GradedByUserId INT,
		User_Score INT NULL,
		Comment NVARCHAR(MAX) NULL
	)
	-- Inserting all graded info for module author
	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		MAX(Comment) as Comment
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
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId
	-- Inserting all graded info for additional evaluators
	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		MAX(Comment) as Comment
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
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId

	-- Capture the Participant status in data set - per Review Submissions tab
	CREATE TABLE #tblAssignmentScores  
	(
	    Assignment_Id INT, 
		User_Id INT,  
		Participant_Status INT, 
		Graded_By_User_Ids NVARCHAR(MAX)
	)  

    -- For all user Ids in #tblUserIds, getting their assignment participant status.  
	INSERT INTO #tblAssignmentScores    
	SELECT      @assignmentId,
				USER_IDS.UserId,
				MAX(CASE WHEN G.Participant_Status is null THEN 0 ELSE G.Participant_Status END) AS Participant_Status,
				'[' + STRING_AGG(CAST(G.GradedByUserId AS nvarchar(MAX)), ',') + ']'
	FROM        #tblUserIds USER_IDS  
	LEFT JOIN   #tblAssignmentGradingStatus G ON G.Participant_User_Id = USER_IDS.UserId
    WHERE       G.Assignment_Id = @assignmentId
	GROUP BY    USER_IDS.UserId 

	UPDATE #tblAssignmentScores
	SET    Participant_Status = (	
			CASE WHEN @allowGrading = 1
				 THEN CASE WHEN @EvaluatorId IN (SELECT value from OPENJSON(Graded_By_User_Ids)) THEN 4 ELSE 3 END
				 ELSE CASE WHEN @EvaluatorId IN (SELECT value from OPENJSON(Graded_By_User_Ids)) THEN 6 ELSE 5 END
			END)
	WHERE Participant_Status = 2

	SELECT     Module_Audiences.User_Id  
	FROM       Module_Audiences   
	INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id  
	INNER JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id  
	LEFT  JOIN #tblAssignmentScores on  Module_Activities_Mapping.Activity_Id = #tblAssignmentScores.Assignment_Id   
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Module_Audiences.User_Id
				AND Module_Audiences.User_Id = #tblAssignmentScores.User_Id  
	WHERE Module_Activities_Mapping.Activity_Id = @assignmentId
    AND ISNULL(Participant_Status,0) = @participantStatus  
    ORDER BY (ISNULL(First_Name,'') + ' ' + ISNULL(Last_Name,''))   
	OFFSET @offset ROWS   
	FETCH NEXT @fetchCount ROWS ONLY

END


GO



CREATE OR ALTER   PROCEDURE [dbo].[GetAssignmentParticipantResponses]
	@assignmentId INT,
	@adminUserId INT
AS
BEGIN

DECLARE @QuestionColumnName AS NVARCHAR(MAX)
DECLARE @UdfColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @QuestionSelectColumnName AS NVARCHAR(MAX)


DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
						WHERE Activity_ID = @assignmentId);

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

SELECT @QuestionColumnName= ISNULL(@QuestionColumnName + ',','') 
       + '[' + QuestionText + ']'
FROM 
(
select  cast(Question_Id as varchar(128))  as QuestionText from 
Question_Collection 
where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1

) AS columnNames

SELECT @QuestionSelectColumnName= ISNULL(@QuestionSelectColumnName + ',','') 
        + QuestionText 
FROM 
(
select  
'[' + cast(Question_Id as varchar(128))  + ']'
+ ' AS '
+ '[' + 
case when len(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(JSON_VALUE(value,'$.text'),'')as NVARCHAR(MAX)), ' ')) > 128
then
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'')as NVARCHAR(MAX)), ' ') as nvarchar(123))+' ...]' 
else 
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'')as NVARCHAR(MAX)), ' ') as nvarchar(128))  + ']'
end
as QuestionText from 
Question_Collection 
CROSS APPLY OPENJSON(Question_Collection.Question_Definition, '$.blocks') as Questions
where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1
group by Question_Context_Id,Question_Id
) AS columnNames



SELECT @UdfColumnName= ISNULL(@UdfColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames


SET @Query = 
N'
select 
[User Name],
[User Id],
[User Status],
[User Email],
' + @QuestionSelectColumnName + ',
' + @UdfColumnName + '
from
(
	select 
	(First_Name + '' '' + Last_Name) as [User Name],
	Users.User_Name as [User Id],
	case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as [User Status],
	Email as [User Email],
	cast(Question_Collection.Question_Id as varchar(128))  AS QuestionText,
	(
		select STRING_AGG(cast(ISNULL(JSON_VALUE(value,''$.text''),'''')as NVARCHAR(MAX)),'' '')
		from 
		OPENJSON(User_Response, ''$.blocks'')
	)
	AS UserResponseText,
	Organisation_Meta_Data_Definitions.Field_Name as fieldName,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	from Question_Collection 
	inner join Question_User_Responses on Question_Collection.Question_Id = Question_User_Responses.Question_Id
	inner join Users on Question_User_Responses.User_Id = Users.User_Id
	left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	inner join #tblUserIds USER_IDS ON USER_IDS.UserId = Question_User_Responses.User_Id
	where Question_Context_Id = ' + cast(@assignmentId as varchar(20)) + ' and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1 and ISJSON(User_Response) = 1
	and exists
	(
		select Participant_User_Id from Assignment_Participants
		where Assignment_Id = ' + cast(@assignmentId as varchar(20)) + ' 
		and Participant_User_Id = Question_User_Responses.User_Id
		and Participant_Status = 2
	)
) as sourcetable
PIVOT 
(
	MAX(UserResponseText) FOR QuestionText in (' + @QuestionColumnName + ')
) as PivotTable
PIVOT 
(
	MAX(fieldValue) FOR fieldName in (' + @UdfColumnName + ')
) as PivotTable1
'

EXEC(@Query)

END


GO



CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentSubmissionsCount]
	@assignmentId INT,
	@adminUserId INT
AS

BEGIN

	--IF OBJECT_ID('tempdb..#tblAssignmentScores') IS NOT NULL  
	--    DROP TABLE #tblAssignmentScores  
	
	DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = @assignmentId);
	DECLARE @moduleAuthor INT = (SELECT TOP 1 Module_Author FROM Modules
								WHERE Module_ID = @moduleId);
	DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
								FROM Assignments WHERE Assignment_Id  = @assignmentId 
								AND Grading_Settings IS NOT NULL AND LEN(Grading_Settings) > 0);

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

	-- Create temp data set with who all graded the assignment
	CREATE TABLE #tblAssignmentGradingStatus  
	(  
		Assignment_Id INT,  
		Participant_User_Id INT,
		Participant_Status INT,
		GradedByUserId INT,
		User_Score INT NULL,
		Comment NVARCHAR(MAX) NULL
	)
	-- Inserting all graded info for module author
	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		MAX(Comment) as Comment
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
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId
	-- Inserting all graded info for additional evaluators
	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		MAX(Comment) as Comment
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
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId

	-- Capture the Participant status in data set - per Review Submissions tab
	CREATE TABLE #tblAssignmentScores  
	(
	    Assignment_Id INT, 
		User_Id INT,  
		Participant_Status INT, 
		Graded_By_User_Ids NVARCHAR(MAX)
	)  

    -- For all user Ids in #tblUserIds, getting their assignment participant status.  
	INSERT INTO #tblAssignmentScores    
	SELECT      @assignmentId,
				USER_IDS.UserId,
				MAX(CASE WHEN G.Participant_Status is null THEN 0 ELSE G.Participant_Status END) AS Participant_Status,
				'[' + STRING_AGG(CAST(G.GradedByUserId AS nvarchar(MAX)), ',') + ']'
	FROM        #tblUserIds USER_IDS  
	LEFT JOIN   #tblAssignmentGradingStatus G ON G.Participant_User_Id = USER_IDS.UserId
    WHERE       G.Assignment_Id = @assignmentId
	GROUP BY    USER_IDS.UserId 

	UPDATE #tblAssignmentScores
	SET    Participant_Status = (	
			CASE WHEN @allowGrading = 1
				 THEN CASE WHEN @EvaluatorId IN (SELECT value from OPENJSON(Graded_By_User_Ids)) THEN 4 ELSE 3 END
				 ELSE CASE WHEN @EvaluatorId IN (SELECT value from OPENJSON(Graded_By_User_Ids)) THEN 6 ELSE 5 END
			END)
	WHERE Participant_Status = 2
	
	SELECT  ISNULL(Participant_Status, 0) AS participantStatus, COUNT(1) AS statusCount   
	FROM   Module_Audiences   
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id  
	LEFT  JOIN #tblAssignmentScores ON Module_Activities_Mapping.Activity_Id = #tblAssignmentScores.Assignment_Id 
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Module_Audiences.User_Id
				AND Module_Audiences.User_Id = #tblAssignmentScores.User_Id  
	WHERE Module_Activities_Mapping.Activity_Id = @assignmentId
	GROUP BY Participant_Status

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
@adminUserId int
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
exec FilterUserIds null,null,null,null,null,@adminUserId,null,null,null,null,null,null,null,null,null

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


CREATE OR ALTER PROCEDURE [dbo].[GetOrganisationReportByUDF]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@fieldId INT
AS
BEGIN
	
--DROP TABLE IF EXISTS #cteUserManager
--DROP TABLE IF EXISTS #cteUserMetaDataUsers
--DROP TABLE IF EXISTS #cteUserDefinedFields
--DROP TABLE IF EXISTS #cteUserDefinedFieldsWithUserIds
--DROP TABLE IF EXISTS #cteModuleIdsForUserDefinedFields
--DROP TABLE IF EXISTS #cteModuleEngagementDetails
--DROP TABLE IF EXISTS #cteAssesmentEngagementDetails
--DROP TABLE IF EXISTS #cteActivityIdsForUserDefinedFields
--DROP TABLE IF EXISTS #cteModuleCountsForUserDefinedFields
	

CREATE TABLE #cteUserManager
(
User_Id INT
)

CREATE TABLE #cteUserMetaDataUsers
(
User_Id INT,
Field_Id INT,
Field_Value NVARCHAR(300)
)

CREATE TABLE #cteUserDefinedFields
(
FieldId INT,
FieldName NVARCHAR(300),
FieldType NVARCHAR(100),
ListId INT,
FieldValue NVARCHAR(300)
)

CREATE TABLE #cteUserDefinedFieldsWithUserIds
(
FieldId INT,
FieldName NVARCHAR(300),
FieldType NVARCHAR(100),
ListId INT,
FieldValue NVARCHAR(300),
UserIds NVARCHAR(MAX)
)

CREATE TABLE #cteModuleIdsForUserDefinedFields
(
Module_Id INT,
FieldId INT,
UserIds NVARCHAR(MAX),
FieldValue NVARCHAR(300)
)

CREATE TABLE #cteModuleCountsForUserDefinedFields
(
Module_Id INT,
FieldId INT,
FieldValue NVARCHAR(300),
UserCount INT,
ParticipationCount decimal(5,2),
CompletionCount decimal(5,2)
)

CREATE TABLE #cteModuleEngagementDetails
(
Module_Id INT,
FieldId INT,
FieldValue NVARCHAR(300),
UserCount INT,
ParticipationPercentage DECIMAL(5,2),
CompletionPercentage  DECIMAL(5,2)
)


CREATE TABLE #cteAssesmentEngagementDetails
(
Activity_ID INT,
FieldId INT,
FieldValue NVARCHAR(300),
UserCount INT,
PassPercentage DECIMAL(5,2),
AverageScore  DECIMAL(5,2)
)

CREATE TABLE #cteActivityIdsForUserDefinedFields
(
Activity_ID INT,
FieldId INT,
UserIds NVARCHAR(MAX),
FieldValue NVARCHAR(300)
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

insert into #cteUserMetaDataUsers

select User_Id,Field_Id,Field_Value from User_Meta_Data where user_id in 
(
	select User_Id from #cteUserManager
) and Field_Id = @fieldId




insert into #cteUserDefinedFields

select distinct #cteUserMetaDataUsers.Field_Id as FieldId,
Organisation_Meta_Data_Definitions.Field_Name as FieldName,
Organisation_Meta_Data_Definitions.Field_Type as FieldType,
null as ListId,
#cteUserMetaDataUsers.Field_Value as FieldValue
from Organisation_Meta_Data_Definitions 
inner join #cteUserMetaDataUsers on Organisation_Meta_Data_Definitions.Field_Id = #cteUserMetaDataUsers.Field_Id
where lower(Field_Type) = 'string'

Union 

select distinct Organisation_Meta_Data_Definitions.Field_Id,
Organisation_Meta_Data_Definitions.Field_Name as FieldName,
Organisation_Meta_Data_Definitions.Field_Type as FieldType,
User_Defined_Fields_List_Master.List_Item_Id as ListId,
List_Item_Value as Field_Value
from Organisation_Meta_Data_Definitions 
inner join #cteUserMetaDataUsers on Organisation_Meta_Data_Definitions.Field_Id = #cteUserMetaDataUsers.Field_Id
inner join User_Defined_Fields_List_Master on #cteUserMetaDataUsers.Field_Id = User_Defined_Fields_List_Master.Field_Id and #cteUserMetaDataUsers.Field_Value = cast(List_Item_Id as nvarchar(300))

insert into #cteUserDefinedFieldsWithUserIds

select 
FieldId,
FieldName,
FieldType,
ListId,
FieldValue,
(
STUFF((SELECT distinct ',' + cast(User_Id as varchar(50))
FROM #cteUserMetaDataUsers
WHERE Field_Id = #cteUserDefinedFields.FieldId and
Field_Value = (case when lower(#cteUserDefinedFields.FieldType) = 'string' then #cteUserDefinedFields.FieldValue else cast(#cteUserDefinedFields.ListId as nvarchar(300)) end)

FOR XML PATH('')
), 1, 1, '')
) as UserIds
from #cteUserDefinedFields


insert into #cteModuleIdsForUserDefinedFields

select distinct Module_Id,FieldId,UserIds,FieldValue 
from #cteUserDefinedFieldsWithUserIds 
CROSS APPLY
(
	SELECT Module_Id,value 
	FROM 
	STRING_SPLIT(UserIds,',') inner join Module_Audiences on value = User_Id
)a


insert into #cteModuleCountsForUserDefinedFields
select 
#cteModuleIdsForUserDefinedFields.Module_Id,
FieldId,
FieldValue,
(
	SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as UserCount,
(
	case when outerModules.Module_Type = 1 then 	
		cast(
				(
					SELECT COUNT(DISTINCT Module_Audiences.User_Id) 
					FROM Module_Audiences
					INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
					INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
					INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
					AND Modules.Module_Type = 1 and Module_Audiences.User_Id in
					(
						SELECT value FROM STRING_SPLIT(UserIds,',')
					)
				)
		as decimal(5,2))
	when outerModules.Module_Type = 2 or outerModules.Module_Type = 3 then 
		cast(
				(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
						AND Modules.Module_Type IN (2,3)
						AND Module_Audiences.Completion_Percentage > 0
						AND User_Id in
						(
							SELECT value FROM STRING_SPLIT(UserIds,',')
						)
				)
		as decimal(5,2))
				
	when outerModules.Module_Type = 4 then 
		cast(
				(
					SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
					INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
					AND Modules.Module_Type= 4
					AND Module_Audiences.Is_Complete = 1
					AND User_Id in
					(
						SELECT value FROM STRING_SPLIT(UserIds,',')
					)
				)
		as decimal(5,2))
				
	end
) as ParticipationCount,
cast
(
	(
		SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Modules.Module_Id = outerModules.Module_Id and  (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Is_Complete = 1 AND User_Id in
		(
			SELECT value FROM STRING_SPLIT(UserIds,',')
		)
	)
as decimal(5,2)) as CompletionCount
from #cteModuleIdsForUserDefinedFields 
INNER JOIN Modules outerModules on #cteModuleIdsForUserDefinedFields.Module_Id = outerModules.Module_Id
where (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))	

insert into #cteModuleEngagementDetails

select 
#cteModuleCountsForUserDefinedFields.Module_Id,
FieldId,
FieldValue,
UserCount,
ParticipationCount / ISNULL(UserCount,1) * 100 as ParticipationPercentage,
CompletionCount / ISNULL(UserCount,1) * 100 as CompletionPercentage
from #cteModuleCountsForUserDefinedFields 



insert into #cteActivityIdsForUserDefinedFields
select
DISTINCT Activities.Activity_ID,FieldId,UserIds,FieldValue  from #cteModuleIdsForUserDefinedFields
INNER JOIN Modules on #cteModuleIdsForUserDefinedFields.Module_Id = Modules.Module_Id
INNER JOIN Module_Activities_Mapping ON #cteModuleIdsForUserDefinedFields.Module_ID = Module_Activities_Mapping.Module_ID
INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
where (Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) 
and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))	

insert into #cteAssesmentEngagementDetails

select
Activity_ID,
FieldId,
FieldValue,
(
	SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
	Learner_Activity_Analytics
	where Activity_Id = outerActivities.Activity_Id and
	User_Id IN
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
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
				SELECT value FROM STRING_SPLIT(UserIds,',')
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
						SELECT value FROM STRING_SPLIT(UserIds,',')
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
from #cteActivityIdsForUserDefinedFields outerActivities

select
FieldName,
FieldValue,
ListId,
(
	SELECT count(distinct Item) FROM UTIL_SplitString(UserIds,',')
) as UserCount,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	) 
	AND EXISTS
	(
		SELECT Module_Id FROM Modules
		WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	)
) as SkillCount,
(
	select count(distinct Modules.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as ModuleCount,
ISNULL
(
	(
		select cast(SUM(UserCount * ParticipationPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteModuleEngagementDetails
		where #cteModuleEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteModuleEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	) 
,0) as ParticipationPercentage,
ISNULL
(
	(
		select cast(SUM(UserCount * CompletionPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteModuleEngagementDetails
		where #cteModuleEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteModuleEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	) 
,0) as CompletionPercentage,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	and (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
	and User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as AssesmentCount,
ISNULL
(
(
	select COUNT(User_Id) from 
	(
		SELECT DISTINCT Module_Audiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID  and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
		and Activity_Type_Id IN (3)
		and Module_Audiences.User_Id in
		(
			SELECT value FROM STRING_SPLIT(UserIds,',')
		)
			
		UNION

		SELECT DISTINCT Module_Audiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID  and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
		and (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')
		and Module_Audiences.User_Id in
		(
			SELECT value FROM STRING_SPLIT(UserIds,',')
		)
	)a
),0) as AssesmentUserCount,
ISNULL
(
(
	(
		select cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where #cteAssesmentEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteAssesmentEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	)
),0) as PassPercentage,
ISNULL
(
(
	(
		select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where #cteAssesmentEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteAssesmentEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	)
),0) as AverageScore
from
#cteUserDefinedFieldsWithUserIds
order by FieldValue

END

GO



CREATE OR ALTER PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT
AS
BEGIN




--DROP TABLE IF EXISTS #tblUserContext
--DROP TABLE IF EXISTS #tblAllowedUserIds


CREATE TABLE #tblUserContext
(
User_Id INT,
User_Context_Names NVARCHAR(200)
)

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)


insert into #tblUserContext
select	
User_Id,
STUFF((SELECT ', ' + ISNULL(User_Context_Terminology_Name,'') + ' View'
from OPENJSON(User_Contexts,'$') 
inner join UserContext_View on value = User_Context_Id

FOR XML PATH('')), 1, 1, '')
FROM Users
where ISJSON(User_Contexts) = 1 



DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)



SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

IF @allowedUserIdsForAdminAccessCount > 0
BEGIN

	insert into #tblAllowedUserIds
	SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId)
	IF NOT EXISTS (SELECT User_Id FROM #tblAllowedUserIds where User_Id = @adminUserId) 
	BEGIN
		INSERT INTO #tblAllowedUserIds (User_Id) values (@adminUserId)
	END

END


SET @Query = N'
select 
(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Name],
Users.User_Name as [User Id],
Email as [User Email],
Mobile_Number as [Mobile Number],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as Status,
Created_On as [Created On],
User_Context_Names as [Allowed Views],
' + @ColumnName + '
from Users
inner join #tblUserContext on Users.User_Id = #tblUserContext.User_Id
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where Users.User_Id in (' + ISNULL(@userIds,'Users.User_Id') + ') and 
(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Users.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
)
order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'

EXEC(@Query)


END

GO



CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsertAndUpdate_User_Meta_Data] ON [dbo].[User_Meta_Data]
FOR INSERT,UPDATE  
AS  

DECLARE @userId INT;  
DECLARE @fieldId INT; 
DECLARE @fieldType NVARCHAR(5); 
DECLARE @fieldValue NVARCHAR(300); 
DECLARE @Query AS NVARCHAR(MAX);

DECLARE umd_trg_cursor CURSOR LOCAL FOR 
SELECT User_Id,INSERTED.Field_Id,Field_Type,Field_Value from Organisation_Meta_Data_Definitions inner join INSERTED  on Organisation_Meta_Data_Definitions.Field_ID = INSERTED.Field_Id

OPEN umd_trg_cursor  
FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue

WHILE @@FETCH_STATUS = 0  
BEGIN
	IF NOT EXISTS (select User_Id from UDF_Summary where User_Id = @userId)
	BEGIN
	
		SET @Query = 'INSERT INTO UDF_Summary(User_Id) values (' + cast(@userId as varchar(10)) + ')'
		EXEC(@Query)
	END

	IF @fieldValue <> ''
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = ''' + REPLACE(@fieldValue,'''','''''') + ''' where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = (
					select NULLIF(User_Defined_Fields_List_Master.List_Item_Value,'''') from User_Defined_Fields_List_Master
					where Field_Id = ' + cast(@fieldId as varchar(10)) + 
					' and List_Item_Id = ' + @fieldValue + '
				) where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END
	ELSE
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = null where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = null where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END

	FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue
END

CLOSE umd_trg_cursor  
DEALLOCATE umd_trg_cursor 

GO

ALTER TABLE [dbo].[User_Meta_Data] ENABLE TRIGGER [TrgAfterInsertAndUpdate_User_Meta_Data]
GO





BEGIN
with cte as (
select * from modules where module_type = 2  and Module_MetaData is not null and Module_Metadata != '' and ISJSON(Module_MetaData) > 0 and JSON_VALUE(Module_MetaData,'$.moduleCourseType') is null  
)
/*Getting only live V1 modules with module course type as null*/
update cte
  set Module_MetaData =  JSON_MODIFY(Module_MetaData,'$.moduleCourseType',50000) 
  END
GO
/*Updated module course type as 50000 for the v1 live module which already created in the system*/