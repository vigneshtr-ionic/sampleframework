

CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentSubmissionsCount]
	@assignmentId INT,
	@adminUserId INT
AS

BEGIN

	--IF OBJECT_ID('tempdb..#tblAssignmentScores') IS NOT NULL  
	--    DROP TABLE #tblAssignmentScores  

	DECLARE @attachmentCount INT = (Select count(1) from Question_Collection qc
	JOIN File_Attachments fa on qc.Question_Id = fa.Attachment_Context_Id
	WHERE 
	Question_Context_Type = 2 
	and Attachment_Context_Type = 4 and qc.Question_Context_Id = @assignmentId);
	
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
	
	SELECT  ISNULL(Participant_Status, 0) AS participantStatus, COUNT(1) AS statusCount,
	@attachmentCount as attachmentCount
	FROM   Module_Audiences   
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id  
	LEFT  JOIN #tblAssignmentScores ON Module_Activities_Mapping.Activity_Id = #tblAssignmentScores.Assignment_Id 
				AND Module_Audiences.User_Id = #tblAssignmentScores.User_Id  
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Module_Audiences.User_Id
	WHERE Module_Activities_Mapping.Activity_Id = @assignmentId
	GROUP BY Participant_Status

END


GO
---- End of Script 1


IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 80)
BEGIN
	INSERT INTO Constants_Email_Types VALUES(80,'Downloading attachments in bulk from {term_learner_n} submissions on a subjective assessment, in zipped file format.',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
	'activityName,moduleName,learnerName,submissionCount,zipLink,moduleTerminology',
	'{{activityName}} Submissions Download Link',
	'Dear {{learnerName}},<br/><br/>All submissions for the below subjective assessment have been zipped and is ready for download. <br/><br/> <b>{{moduleTerminology}} Name:</b> {{moduleName}} <br/><br/> <b>Subjective Assessment Activity Name:</b> {{activityName}} <br/><br/><b> Number of Submissions:</b> {{submissionCount}} <br/><br/> Click <a href="{{zipLink}}">here</a> to download.(<b>NOTE:</b> The download link will expire in 48 hours.)',
	'<br/><br/><b>Regards,</b><br/> Administrator<br/><br/>',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{}',
	NULL)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 81)
BEGIN
	INSERT INTO Constants_Email_Types VALUES(81,'Downloading {term_learner_n} certificates in bulk, in zipped file format.',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
	'learnerName,zipLink',
	'Certificates Download Link',
	'Dear {{learnerName}},<br/><br/>The certificates for all learners for whom you triggered a download request, have been zipped and is ready for download. <br/><br/>Click <a href="{{zipLink}}">here</a> to download.(<b>NOTE:</b> The download link will expire in 48 hours.)',
	'<br/><br/><b>Regards,</b><br/> Administrator<br/><br/>',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{}',
	NULL)
END
GO
---- End of Script 2



IF COL_LENGTH('Users', 'User_Preferred_Language')  IS NULL
BEGIN
	ALTER TABLE Users
		ADD User_Preferred_Language  NVARCHAR(50) NULL 
END
GO

IF COL_LENGTH('Users_DELETED', 'User_Preferred_Language')  IS NULL
BEGIN
	ALTER TABLE Users_DELETED
		ADD User_Preferred_Language  NVARCHAR(50) NULL 
END
GO

IF (SELECT JSON_VALUE(Setting_Value, '$.clientDefaults.capturePreferredLanguage') FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
    PRINT 'Adding capturePreferredLanguage property in clientDefaults under Setting_Id = 42';
    UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.clientDefaults.capturePreferredLanguage', CAST(0 AS BIT))
	where Setting_Id = 42
END
ELSE
    PRINT 'capturePreferredLanguage property is already exists in clientDefaults under Setting_Id = 42';
GO

---- End of Script 3
