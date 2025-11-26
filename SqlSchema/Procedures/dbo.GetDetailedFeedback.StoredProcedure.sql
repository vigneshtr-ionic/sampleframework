-- =======================================================
-- Create Stored Procedure Template for Azure SQL Database
-- =======================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:      <Author, , Name>
-- Create Date: <Create Date, , >
-- Description: <Description, , >
-- =============================================


CREATE OR ALTER PROCEDURE [dbo].[GetDetailedFeedback]
(
	@AssignmentId INT,
	@EvaluatorId INT,
	@byUser BIT,
    @searchText NVARCHAR (150),
    @searchTextEncrypted NVARCHAR(150),
	@offset INT, 
	@limit INT, 
	@orderBy NVARCHAR (50), 
	@orderByType NVARCHAR (4)
)
AS
BEGIN
	DECLARE @moduleId INT = (
		SELECT 
			Module_Id 
		FROM Module_Activities_Mapping 
		WHERE Activity_ID = @AssignmentId
	)


	 --DROP TABLE IF EXISTS #tblAllowedUserIds,
 	-- 					 	#tblAssignmentUsersMapping,
	 --						#tblByUsersMapping,
	 --						#tblAssignmentUserQuestionGradedBy,
	 --						#tblAssignmentUserGradedByEvaluator,
	 --				    	#tblQuestionUserMapping,
	 --						#tblQuestionDefinitions,
	 --				    	#tblQuestionName,
	 --						#tblByQuestionMapping

	DECLARE @Security_Settings INT = 41;

	SET @searchText =  REPLACE(@searchText,'''','''''')


	DECLARE @ColumnEncryptionEnabled AS BIT = (	SELECT 
													CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
												FROM Application_Settings
												WHERE Setting_Id = @Security_Settings );
	CREATE TABLE #tblAllowedUserIds
	(
		UserId INT
	);

	CREATE TABLE #tblAssignmentUsersMapping
	(
		UserId INT,
		UserName NVARCHAR(MAX),
		ProfilePic NVARCHAR(MAX),
		ReattemptCount INT,
		EnrolledOn DateTime
	);

	CREATE TABLE #tblByUsersMapping
	(
		UserId INT,
		UserName NVARCHAR(MAX),
		ProfilePic NVARCHAR(MAX),
		ReattemptCount INT,
		EnrolledOn DateTime,
		CompletionStatus INT
	);

	CREATE TABLE #tblAssignmentUserQuestionGradedBy
	(
		QuestionId INT,
		UserId INT,
		GradedBy NVARCHAR(MAX),
		UpdatedOn DateTime
	);

	CREATE TABLE #tblAssignmentUserGradedByEvaluator
	(
		UserId INT,
		GradedBy NVARCHAR(MAX)
	);

	CREATE TABLE #tblQuestionUserMapping
	(
		QuestionId INT, 
		LearnerAttempted INT, 
		ReporteesEvaluated INT
	);


	CREATE TABLE #tblQuestionDefinitions
	(
		QuestionId INT, 
		QuestionDefinition NVARCHAR(MAX)
	);

	CREATE TABLE #tblQuestionName
	(
		questionId INT, 
		questionName NVARCHAR(MAX)
	);

	CREATE TABLE #tblByQuestionMapping
	(
		QuestionId INT, 
		QuestionName NVARCHAR(MAX), 
		LearnerAttempted INT, 
		ReporteesEvaluated INT
	);
    CREATE TABLE #FilteredUserIDs (UserId INT);

	INSERT INTO #tblAllowedUserIds
		SELECT 
			User_Id 
		FROM dbo.GetAllowedUserIdsForAdminAccess(@EvaluatorId)

	DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(1) FROM #tblAllowedUserIds)

	DECLARE @userMappingQuery  NVARCHAR(MAX) = N'WITH MaxAttempts AS (
			SELECT
				ap.Participant_User_Id,
				ISNULL(MAX(app.Attempt_Number),0) AS MaxAttemptNumber
			FROM Assignment_Participants ap
			LEFT JOIN Assignment_Participants_Past_Attempts app 
				ON ap.Assignment_Id = app.Assignment_Id 
				AND ap.Participant_User_Id = app.Participant_User_Id
			WHERE ap.Assignment_id = ' + CAST(@AssignmentId AS NVARCHAR(20)) + '
			GROUP BY ap.Participant_User_Id
		)
		SELECT
			u.User_Id AS UserId,
    ' + CASE WHEN @ColumnEncryptionEnabled = 1 THEN 'NULL' ELSE 'u.Display_Name' END + ' AS UserName,
			u.Profile_Pic AS ProfilePic,
			mat.MaxAttemptNumber,
			ma.Published_On AS EnrolledOn
		FROM Users u
		JOIN Assignment_Participants ap ON ap.Participant_User_Id =  u.User_id
		'+ IIF(@allowedUserIdsForAdminAccessCount > 0,N' JOIN #tblAllowedUserIds aui ON ap.Participant_User_Id = aui.UserId ',' ') +'
		JOIN MaxAttempts mat ON mat.Participant_User_Id = ap.Participant_User_Id
		JOIN Module_Audiences ma ON ma.Module_Id = '+ CAST(@moduleId AS NVARCHAR(20)) +' AND ap.Participant_User_Id = ma.User_Id
		JOIN Assignment_Participants_Metadata apm ON apm.Assignment_Id = ap.Assignment_Id AND apm.Participant_User_Id = ap.Participant_User_Id
		WHERE ap.Assignment_id = '+ CAST(@AssignmentId AS NVARCHAR(20)) +'
		AND ap.Participant_Status > 1
		AND apm.Evaluator_Id = '+ CAST(@evaluatorId AS NVARCHAR(20)) +'
		'+ IIF( @byUser = 1 , ' AND apm.Is_Evaluated = 0  ', '  ')+''  

	INSERT INTO #tblAssignmentUsersMapping
		EXEC(@userMappingQuery)

	INSERT INTO #tblAssignmentUserQuestionGradedBy
		SELECT 
			q.Question_Id AS QuestionId,
			q.User_Id AS UserId,
			additionalEvaluations.gradedByUserId AS GradedBy,
			MAX(q.Updated_On) AS UpdatedOn 
		FROM Question_User_Responses q
		JOIN Question_Collection qc ON qc.Question_Id = q.Question_Id
		JOIN #tblAssignmentUsersMapping tum on tum.UserId = q.User_Id
		OUTER APPLY   
		(
			SELECT gradedByUserId FROM OPENJSON
			(
				IIF(
					ISNULL(q.User_Response_MetaData, '') = '',
					'{}',
					IIF(
						ISJSON(q.User_Response_MetaData) = 1,
						q.User_Response_MetaData
						, '{}'
						)
					), 
				N'$.additionalEvaluations'
			)
			WITH 
			(
				gradedByUserId INT
			)
			UNION
			SELECT JSON_VALUE(
								IIF(ISJSON(q.User_Response_MetaData) = 1,
									q.User_Response_MetaData,
									'{}'
									)
								,'$.gradedByUserId'
							)
		) AS additionalEvaluations
		WHERE qc.Question_Context_Id = @AssignmentId
		GROUP BY q.Question_Id,q.User_Id, additionalEvaluations.gradedByUserId


	
	INSERT INTO #tblAssignmentUserGradedByEvaluator
		SELECT 
			UserId AS UserId,
			'['+STRING_AGG(GradedBy,',')+']' AS GradedBy
		FROM #tblAssignmentUserQuestionGradedBy
		Where GradedBy = @EvaluatorId
		GROUP BY UserId

	INSERT INTO #tblByUsersMapping
	SELECT 
		tum.UserId AS UserId,
		UserName,
		ProfilePic,
		ReattemptCount,
		EnrolledOn,
		CASE WHEN GradedBy IS NOT NULL THEN 4 ELSE 2 END AS CompletionStatus
	FROM #tblAssignmentUsersMapping tum
	LEFT JOIN #tblAssignmentUserGradedByEvaluator tag ON tum.UserId = tag.UserId

	INSERT INTO #tblQuestionUserMapping
	SELECT 
		a.QuestionId as questionId,
		Count(DISTINCT UserId) as learnerAttempted,
		(
			SELECT 
				COUNT(UserId) 
			FROM #tblAssignmentUserQuestionGradedBy 
			WHERE Gradedby = @evaluatorId 
			AND QuestionId = a.QuestionId
		)  AS reporteesEvaluated
	FROM #tblAssignmentUserQuestionGradedBy a
	GROUP BY a.QuestionId

	INSERT INTO #tblQuestionDefinitions
		SELECT
			DISTINCT qc.Question_Id ,qc.Question_Definition 
		FROM Question_User_Responses q 
		INNER JOIN Question_Collection qc ON q.Question_Id=qc.Question_Id
		where qc.Question_Context_Id=@AssignmentId

	INSERT INTO #tblQuestionName
		SELECT 
			DISTINCT qc.questionId ,STRING_AGG(blocks.text, ' <br/> ') as questionName 
		FROM #tblQuestionDefinitions qc 
		OUTER APPLY  OPENJSON
		(
			IIF
				(
					ISNULL(qc.questionDefinition, '') = '', 
					'{}', 
					IIF(ISJSON(qc.questionDefinition) = 1,
					qc.questionDefinition,
					'{}')
				), 
				N'$.blocks'
		)
		WITH
		(
			text NVARCHAR(MAX)
		)
		AS blocks
		GROUP BY qc.questionId

	INSERT INTO #tblByQuestionMapping
		SELECT 
			qum.questionId,qc.questionName, qum.learnerAttempted, qum.reporteesEvaluated
		FROM #tblQuestionUserMapping qum
		INNER JOIN #tblQuestionName qc ON qc.questionId= qum.questionId
		WHERE qum.learnerAttempted <> qum.reporteesEvaluated

	DECLARE @searchQuery NVARCHAR(200)=''
	DECLARE @sortQuery NVARCHAR(200)=' order by '+ @orderBy + ' ' + @orderByType 
	DECLARE @offsetQuery NVARCHAR(200)=	' OFFSET ' + CAST (@offset AS NVARCHAR (100)) + ' ROWS FETCH NEXT ' + CAST (@limit AS NVARCHAR (100)) + ' ROWS ONLY ';

	IF @byUser = 1
	BEGIN
		DECLARE @sql NVARCHAR(MAX);

		IF (@ColumnEncryptionEnabled = 1 AND @searchTextEncrypted IS NOT NULL)
	BEGIN
    INSERT INTO #FilteredUserIDs
    EXEC FilterUserIdsForEncryptedDB 
        NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
        NULL,NULL,NULL,NULL,
        @searchTextEncrypted,
        NULL,NULL,NULL,NULL;

    SELECT COUNT(*) AS TotalCount FROM #FilteredUserIDs;

    SET @sql = N'
        SELECT 
            bu.UserId, 
            u.Display_Name AS UserName, 
            bu.ProfilePic, 
            bu.ReattemptCount, 
            bu.EnrolledOn, 
            bu.CompletionStatus
        FROM #tblByUsersMapping bu
        INNER JOIN Users u ON u.User_Id = bu.UserId
        INNER JOIN #FilteredUserIDs f ON f.UserId = bu.UserId
        ' + @sortQuery + @offsetQuery;

    EXEC sp_executesql @sql;
    END		ELSE IF (@searchText IS NOT NULL AND LTRIM(RTRIM(@searchText)) <> '')
		BEGIN
			DECLARE @pattern NVARCHAR(400) = N'%' + @searchText + N'%';
			SET @sql = N'
				SELECT COUNT(bu.UserId) AS TotalCount
				FROM #tblByUsersMapping bu
				INNER JOIN Users u ON u.User_Id = bu.UserId
				WHERE u.Display_Name LIKE @pattern;

				SELECT bu.UserId, u.Display_Name AS UserName, bu.ProfilePic, bu.ReattemptCount, bu.EnrolledOn, bu.CompletionStatus
				FROM #tblByUsersMapping bu
				INNER JOIN Users u ON u.User_Id = bu.UserId
				WHERE u.Display_Name LIKE @pattern' + @sortQuery + @offsetQuery;

			EXEC sp_executesql @sql, N'@pattern NVARCHAR(400)', @pattern = @pattern;
		END
		ELSE
		BEGIN
			SET @sql = N'
				SELECT COUNT(bu.UserId) AS TotalCount
				FROM #tblByUsersMapping bu;

				SELECT bu.UserId, u.Display_Name AS UserName, bu.ProfilePic, bu.ReattemptCount, bu.EnrolledOn, bu.CompletionStatus
				FROM #tblByUsersMapping bu
				INNER JOIN Users u ON u.User_Id = bu.UserId' + @sortQuery + @offsetQuery;

			EXEC sp_executesql @sql;
		END
	END
    ELSE
    BEGIN
	DECLARE @QuestionSearchQuery NVARCHAR(MAX);
		IF(@searchText!='')
		BEGIN
			SET @QuestionSearchQuery=' where questionName like ''%'+@searchText+'%'' '
		END
		EXEC
		('
			SELECT 
				COUNT(questionId) 
			FROM #tblByQuestionMapping '
			+@QuestionSearchQuery+'
			SELECT
				questionId, questionName, learnerAttempted, reporteesEvaluated
			FROM #tblByQuestionMapping'
			+ @QuestionSearchQuery 
			+ @sortQuery 
			+ @offsetQuery
		)
	END
END
GO
