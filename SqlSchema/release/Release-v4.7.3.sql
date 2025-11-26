

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.GetCurrentSkillProficiencyLevelForLXP(@assessmentScore DECIMAL(18,2))         
RETURNS INT 
AS          
BEGIN   

	DECLARE @computedProf INT = 0;

    IF @assessmentScore >= 90
    BEGIN 
        SET @computedProf = 5
    END
    ELSE IF @assessmentScore >= 70
    BEGIN 
        SET @computedProf = 4
    END
    ELSE IF @assessmentScore >= 50
    BEGIN 
        SET @computedProf = 3
    END
    ELSE IF @assessmentScore >= 30
    BEGIN 
        SET @computedProf = 2
    END
    ELSE IF @assessmentScore >= 10
    BEGIN 
        SET @computedProf = 1
    END

    RETURN @computedProf;
END
GO
---- End of Script 1


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.GetTargetLearningHoursForLXP(@assessmentScore DECIMAL(18,2))         
RETURNS DECIMAL(18,2)         
AS          
BEGIN   
    DECLARE @baseLearningHours INT = (
        SELECT 
            JSON_VALUE(Setting_Value, '$.lxpConfigurations.defaults.baseLearningHours') 
        FROM Application_Settings 
        WHERE Setting_Id = 42 AND ISJSON(Setting_Value) = 1
    );
    DECLARE @currentProficiencyLevel INT = (SELECT dbo.GetCurrentSkillProficiencyLevelForLXP(@assessmentScore));

	DECLARE @targetLearningHours DECIMAL(18,2) = NULL;

    IF @currentProficiencyLevel = 0
    BEGIN 
        SET @targetLearningHours = ((10 - @assessmentScore) / 10.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 1
    BEGIN 
        SET @targetLearningHours = ((30 - @assessmentScore) / 20.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 2
    BEGIN 
        SET @targetLearningHours = ((50 - @assessmentScore) / 20.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 3
    BEGIN 
        SET @targetLearningHours = ((70 - @assessmentScore) / 20.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 4
    BEGIN 
        SET @targetLearningHours = ((90 - @assessmentScore) / 20.0) * @baseLearningHours
    END

    RETURN @targetLearningHours;
END
GO
---- End of Script 2


CREATE OR ALTER TRIGGER [dbo].[TrgAfterUpdated_Evaluation_Audience_Completion] ON [dbo].[Evaluation_Audiences]
FOR UPDATE
AS
IF UPDATE(Evaluation_Status)
BEGIN
  DECLARE @evaluationId INT;
  DECLARE @evaluationRunId INT;
  DECLARE @evaluatorUserId INT;
  DECLARE @evaluationQuestionId INT;
  DECLARE @externalQuestionId NVARCHAR(100);
  DECLARE @points INT;
  DECLARE @yesOrNo BIT;
  DECLARE @choice NVARCHAR(MAX);
  DECLARE @EVALUATION_TYPE__MODULE INT = 1,
          @EVALUATION_TYPE__360 INT = 2,
          @EVALUATION_TYPE__STANDALONE INT = 3,
          @EVALUATION_TYPE__OJT INT = 5;
  DECLARE @AGGREGATION_TYPE__COUNT INT = 1,
      @AGGREGATION_TYPE__SUM INT = 2,
      @AGGREGATION_TYPE__AVG INT = 3;

  DECLARE evaluation_responses_cursor CURSOR LOCAL FOR
  SELECT
    ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, ER.External_Question_Id, ER.Points,
    ER.Yes_Or_No, ER.Choice
  FROM INSERTED EA
  JOIN DELETED DEA
    ON EA.Evaluation_Audience_Id = DEA.Evaluation_Audience_Id
  JOIN Evaluations E
    ON E.Evaluation_Id = EA.Evaluation_Id
  JOIN Evaluation_Responses ER
    ON ER.Evaluation_Id = EA.Evaluation_Id
    AND ER.Evaluation_Run_Id = EA.Evaluation_Run_Id
    AND ER.Evaluator_User_Id = EA.Evaluator_User_Id
  WHERE
    -- including OJT type also to support partial save
    -- including 360 feedback for lxp essentials(only for proficiency scale questions)
    (E.Evaluation_Type = @EVALUATION_TYPE__OJT
      AND EA.Evaluation_Status = 7 AND DEA.Evaluation_Status <> 7)
    OR (E.Evaluation_Type IN (@EVALUATION_TYPE__MODULE, @EVALUATION_TYPE__STANDALONE)
      AND EA.Evaluation_Status = 1 AND DEA.Evaluation_Status <> 1)
    OR (E.Evaluation_Type = @EVALUATION_TYPE__360
      AND EA.Evaluation_Status = 1 AND DEA.Evaluation_Status <> 1
      AND EXISTS (SELECT 1 FROM [dbo].[Evaluation_Questions]
        WHERE Evaluation_Question_Type = 3 AND Evaluation_Question_Sub_Type = 10))


  OPEN evaluation_responses_cursor
  FETCH NEXT FROM evaluation_responses_cursor
    INTO @evaluationId, @evaluationRunId, @evaluatorUserId, @evaluationQuestionId, @externalQuestionId, @points, @yesOrNo, @choice

  WHILE @@FETCH_STATUS = 0
  BEGIN
    DECLARE @count INT = NULL
    DECLARE @sum DECIMAL = NULL
    DECLARE @choices NVARCHAR(MAX) = NULL
    DECLARE @questionType INT = NULL

    SELECT @questionType = Evaluation_Question_Type
    FROM Evaluation_Questions
    WHERE Evaluation_Id = @evaluationId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)

    -- Count Aggregation for NULL
    UPDATE Evaluation_Aggregations
      SET Updated_On = GETUTCDATE(),
      @count = ISNULL(Aggregation_Value,0) + 1,
      Aggregation_Value = ISNULL(Aggregation_Value,0) + 1
    WHERE
    Evaluation_Id  = @evaluationId
    AND Evaluation_Run_Id IS NULL
    AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
    AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
    AND Aggregation_Type = @AGGREGATION_TYPE__COUNT

    -- SUM Aggregation  for NULL
    UPDATE Evaluation_Aggregations
      SET Updated_On = GETUTCDATE(),
      @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),
      Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0)
    WHERE
    Evaluation_Id  = @evaluationId
    AND Evaluation_Run_Id IS NULL
    AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
    AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
    AND Aggregation_Type = @AGGREGATION_TYPE__SUM

    -- AVG Aggregation for NULL
    UPDATE Evaluation_Aggregations
      SET Updated_On = GETUTCDATE(),
      Aggregation_Value = CASE WHEN @count <> 0 THEN  @sum/@count ELSE 0 END
    WHERE
    Evaluation_Id  = @evaluationId
    AND Evaluation_Run_Id IS NULL
    AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
    AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
    AND Aggregation_Type = @AGGREGATION_TYPE__AVG

    IF @evaluationRunId IS NOT NULL
    BEGIN
      -- Count Aggregation
      UPDATE Evaluation_Aggregations
        SET Updated_On = GETUTCDATE(),
        @count = ISNULL(Aggregation_Value,0) + 1,
        Aggregation_Value = ISNULL(Aggregation_Value,0) + 1
      WHERE
      Evaluation_Id  = @evaluationId
      AND Evaluation_Run_Id = @evaluationRunId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type = @AGGREGATION_TYPE__COUNT

      -- SUM Aggregation
      UPDATE Evaluation_Aggregations
        SET Updated_On = GETUTCDATE(),
        @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),
        Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0)
      WHERE
      Evaluation_Id  = @evaluationId
      AND Evaluation_Run_Id = @evaluationRunId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type = @AGGREGATION_TYPE__SUM

      -- AVG Aggregation
      UPDATE Evaluation_Aggregations
        SET Updated_On = GETUTCDATE(),
        Aggregation_Value = CASE WHEN @count <> 0 THEN  @sum/@count ELSE 0 END
      WHERE
      Evaluation_Id = @evaluationId
      AND Evaluation_Run_Id = @evaluationRunId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type = @AGGREGATION_TYPE__AVG

    END

    -- Updating Choices for COUNT
    IF @questionType = 1
    BEGIN
      UPDATE Evaluation_Aggregations
        SET Choices =
        (
          SELECT [label],
            CASE
              WHEN [label] = CAST(@points AS VARCHAR(5)) THEN aggregateValue + 1
              ELSE aggregateValue
            END AS aggregateValue
          FROM OPENJSON(Choices)
          WITH
          (
            [label] NVARCHAR(200) '$.label',
            aggregateValue DECIMAL '$.aggregateValue'
          )
          FOR JSON PATH
        ),
        Updated_On = GETUTCDATE()
      WHERE
      Evaluation_Id = @evaluationId
      AND (Evaluation_Run_Id = @evaluationRunId OR Evaluation_Run_Id IS NULL)
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)
    END
    ELSE IF @questionType = 2
    BEGIN
      UPDATE Evaluation_Aggregations
        SET Choices =
        (
          SELECT [label],
            CASE
              WHEN [label] = 'yes' AND @yesOrNo = 1 THEN aggregateValue + 1
              WHEN [label] = 'no' AND @yesOrNo = 0 THEN aggregateValue + 1
              ELSE aggregateValue
            END AS aggregateValue
          FROM OPENJSON(Choices)
          WITH
          (
            [label] NVARCHAR(200) '$.label',
            aggregateValue DECIMAL '$.aggregateValue'
          )
          FOR JSON PATH
        ),
        Updated_On = GETUTCDATE()
      WHERE
      Evaluation_Id = @evaluationId
      AND (Evaluation_Run_Id = @evaluationRunId OR Evaluation_Run_Id IS NULL)
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)
    END
    ELSE IF @questionType = 3
    BEGIN
      UPDATE Evaluation_Aggregations
          SET Choices =
          (
            SELECT [label],
              CASE
              WHEN [label] = @choice
                OR
                ( ISJSON(@choice) = 1
                  AND
                  EXISTS
                  ( SELECT [value]
                    FROM OPENJSON(@choice)
                    WHERE [value] = [label]
                  )
                )
              THEN aggregateValue + 1
              ELSE aggregateValue
              END AS aggregateValue
            FROM OPENJSON(Choices)
            WITH
            (
              [label] NVARCHAR(300) '$.label',
              aggregateValue DECIMAL '$.aggregateValue'
            )
            FOR JSON PATH
          ),
        Updated_On = GETUTCDATE()
        WHERE
        Evaluation_Id = @evaluationId
        AND (Evaluation_Run_Id = @evaluationRunId OR Evaluation_Run_Id IS NULL)
        AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
        AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
        AND Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)
    END

    FETCH NEXT FROM evaluation_responses_cursor
      INTO @evaluationId, @evaluationRunId, @evaluatorUserId, @evaluationQuestionId, @externalQuestionId, @points, @yesOrNo, @choice
  END

  CLOSE evaluation_responses_cursor
  DEALLOCATE evaluation_responses_cursor
END
GO
---- End of Script 3


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModule]
 @moduleId INT
AS  
BEGIN 
	BEGIN TRY      
	 BEGIN TRANSACTION      
	 	--ModuleState
		DECLARE @moduleState_DRAFT INT = 1

		--ModuleType
		DECLARE @moduleType_LIVE INT = 2
		DECLARE @moduleType_CLASSROOM INT = 4

		--UserCertificateTypes
		DECLARE @UserCertificateTypes_INTERNAL_MODULE INT = 1

		DECLARE @moduleActivityIds NVARCHAR(MAX) = ''
		DECLARE @canDeleteLearnerAnalytics BIT = 0
		DECLARE @moduleReopened BIT
		DECLARE @moduleType INT
		DECLARE @moduleState INT

		SELECT @moduleType = Module_Type,
			   @moduleState = Module_State, 
			   @moduleReopened = CASE WHEN Module_Metadata IS NOT NULL AND ISJSON(Module_Metadata) > 0 THEN CAST(ISNULL(JSON_VALUE(Module_Metadata,'$.isReopened'),0) AS BIT) 
									  ELSE 0  END 
		FROM Modules WHERE Module_ID  = @moduleId

		DECLARE @str_moduleId NVARCHAR(20) 
		SET @str_moduleId = CAST(@moduleId AS NVARCHAR(20))

		DECLARE @whereConditionForModule_Id NVARCHAR(MAX)      
		SET @whereConditionForModule_Id = 'WHERE Module_Id = ' + @str_moduleId
				
		DECLARE @whereConditionForCertificate_Id NVARCHAR(MAX)      
		SET @whereConditionForCertificate_Id ='WHERE Certificate_Type = '+ CAST(@UserCertificateTypes_INTERNAL_MODULE AS NVARCHAR(20)) +' AND Certificate_Entity_Id = ' + @str_moduleId

		EXEC InsertToDeletedTable 'Module_Tag_Mapping',@whereConditionForModule_Id;      
		DELETE FROM Module_Tag_Mapping WHERE Module_Id = @moduleId

		EXEC InsertToDeletedTable 'Module_User_Defined_Field_Associations',@whereConditionForModule_Id;      
		DELETE FROM Module_User_Defined_Field_Associations WHERE Module_Id = @moduleId	

		EXEC [DeleteModuleDependencies] @moduleId
		IF(@moduleState <> @moduleState_DRAFT OR @moduleReopened = 1 OR @moduleType IN (@moduleType_LIVE, @moduleType_CLASSROOM))
		BEGIN 
			EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForModule_Id;      
			DELETE FROM Module_Audiences WHERE Module_Id = @moduleId
		END

		-- Related Activities for the Module
		SET @moduleActivityIds =
				(
					SELECT DISTINCT STRING_AGG( Activities.Activity_ID,',') FROM Activities INNER JOIN Module_Activities_Mapping 
					ON Activities.Activity_ID = Module_Activities_Mapping.Activity_ID AND Module_Activities_Mapping.Module_ID = @moduleId
				)	 
	
		IF(@moduleActivityIds IS NOT NULL AND @moduleActivityIds <> '')
		BEGIN
			EXEC [DeleteModuleActivities] @moduleActivityIds
		END

		EXEC [DeleteModuleBuzzPosts] @moduleId

		EXEC [DeleteModuleJourneys] @moduleId

		EXEC [DeleteModuleEvaluations] @moduleId

		EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForCertificate_Id;
		DELETE from User_Certificates WHERE Certificate_Type = @UserCertificateTypes_INTERNAL_MODULE AND Certificate_Entity_Id = @moduleId

		--Delete notification mapped to the module
		DELETE FROM Custom_Email_Notification WHERE Module_Id = @moduleId

		EXEC [UpdateCoachingProgress] null,@moduleId, null, 1/*For deleteModule - only ModuleId is required*/

		--Reduce the module count in skills table
		UPDATE SKILLS SET Skill_Modules_Count = Skill_Modules_Count - 1 FROM SKILLS INNER JOIN Modules 
		ON SKILLS.Skill_ID = Modules.Skill_ID WHERE Modules.Module_ID = @moduleId

		EXEC InsertToDeletedTable 'Modules',@whereConditionForModule_Id;
		DELETE from Modules Where Module_Id= @moduleId

	 COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH
END

GO
---- End of Script 4


CREATE OR ALTER FUNCTION dbo.CalculateAssessmentScoreForSkillBasedEvaluation (@score FLOAT)
RETURNS FLOAT
AS
BEGIN
    DECLARE @assessmentScore FLOAT;

    SET @assessmentScore =
        CASE
            WHEN @score BETWEEN 0 AND 0.9 THEN @score * 10
            WHEN @score BETWEEN 1.0 AND 1.9 THEN 10 + (@score - 1.0) * 20
            WHEN @score BETWEEN 2.0 AND 2.9 THEN 30 + (@score - 2.0) * 20
            WHEN @score BETWEEN 3.0 AND 3.9 THEN 50 + (@score - 3.0) * 20
            ELSE 70 + (@score - 4.0) * 20
        END;

    RETURN @assessmentScore;
END;
---- End of Script 5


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
			u.Display_Name AS UserName,
			u.Profile_Pic AS ProfilePic,
			mat.MaxAttemptNumber,
			ma.Published_On AS EnrolledOn
		FROM Users u
		JOIN Assignment_Participants ap ON ap.Participant_User_Id =  u.User_id
		'+ IIF(@allowedUserIdsForAdminAccessCount > 0,N' JOIN #tblAllowedUserIds aui ON ap.Participant_User_Id = aui.User_Id ',' ') +'
		JOIN MaxAttempts mat ON mat.Participant_User_Id = ap.Participant_User_Id
		JOIN Module_Audiences ma ON ma.Module_Id = '+ CAST(@moduleId AS NVARCHAR(20)) +' AND ap.Participant_User_Id = ma.User_Id
		OUTER APPLY OPENJSON(ap.Participant_Metadata) 
		WITH
		(
			evaluatorId INT,
			isEvaluated BIT
		) Evaluator
		WHERE ap.Assignment_id = '+ CAST(@AssignmentId AS NVARCHAR(20)) +'
		AND ap.Participant_Status > 1
		AND ISJSON(ap.Participant_Metadata) = 1
		AND Evaluator.evaluatorId = '+ CAST(@evaluatorId AS NVARCHAR(20)) +'
		'+ IIF( @byUser = 1 , ' AND Evaluator.isEvaluated = 0  ', '  ')+''  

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
		IF(@searchText!='')
		BEGIN
			IF (1 = ISNULL(@ColumnEncryptionEnabled,0))
				SET @searchQuery=' where userName = '+@searchTextEncrypted+''
			ELSE
				SET @searchQuery=' where userName like ''%'+@searchText+'%'' '
		END
		EXEC
		('
			SELECT COUNT(userId) 
			FROM #tblByUsersMapping 
			'+@searchQuery+'
			SELECT 
				userId, UserName, ProfilePic, ReattemptCount, EnrolledOn as enrolledOn, CompletionStatus 
			FROM #tblByUsersMapping'
			+ @searchQuery 
			+ @sortQuery 
			+ @offsetQuery
		)
	END
	ELSE 
	BEGIN
		IF(@searchText!='')
		BEGIN
			SET @searchQuery=' where questionName like ''%'+@searchText+'%'' '
		END
		EXEC
		('
			SELECT 
				COUNT(questionId) 
			FROM #tblByQuestionMapping '
			+@searchQuery+'
			SELECT
				questionId, questionName, learnerAttempted, reporteesEvaluated
			FROM #tblByQuestionMapping'
			+ @searchQuery 
			+ @sortQuery 
			+ @offsetQuery
		)
	END
END
GO
---- End of Script 6


/****** Object:  StoredProcedure [dbo].[DeleteUserDefinedField]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[DeleteUserDefinedField]
GO
/****** Object:  StoredProcedure [dbo].[DeleteUserDefinedField]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO
CREATE   PROCEDURE [dbo].[DeleteUserDefinedField]
	@fieldId INT
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION

		DECLARE @whereCondition NVARCHAR(MAX)
		SET @whereCondition = 'Where Field_Id = ' + CAST(@fieldId AS VARCHAR(20))
		
		EXEC InsertToDeletedTable 'Module_User_Defined_Field_Associations',@whereCondition
		DELETE FROM Module_User_Defined_Field_Associations Where Field_Id = @fieldId

		EXEC InsertToDeletedTable 'UDFS_Mapping_Field_Value_Associations',@whereCondition
		DELETE FROM UDFS_Mapping_Field_Value_Associations Where Field_Id = @fieldId

		EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereCondition
		DELETE FROM Admin_User_Data_Access_Restrictions Where Field_Id = @fieldId

		EXEC InsertToDeletedTable 'User_Defined_Fields_List_Master',@whereCondition
		DELETE FROM User_Defined_Fields_List_Master Where Field_Id = @fieldId

		EXEC InsertToDeletedTable 'User_Meta_Data',@whereCondition
		DELETE FROM User_Meta_Data Where Field_Id = @fieldId

		EXEC InsertToDeletedTable 'Organisation_Meta_Data_Definitions',@whereCondition
		DELETE FROM Organisation_Meta_Data_Definitions Where Field_Id = @fieldId

		EXEC UpdateUdfAssociationSettingOnUdfDeletion @fieldId
		
	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO
---- End of Script 7


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER  PROCEDURE [dbo].[UpdateUdfAssociationSettingForListDeletion]    
 @elementToRemove INT

AS  
      
BEGIN     

DECLARE @appSettingId INT = 34;
DECLARE @appJson NVARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = @appSettingId);
DECLARE @updatedJson NVARCHAR(MAX);
DECLARE @fieldId INT;

IF ISJSON(JSON_QUERY(@appJson, '$.learnerLandingPage.default.widgets')) > 0
BEGIN
    DROP TABLE IF EXISTS #tblWidgets;
	DROP TABLE IF EXISTS #tbludfmapping;
	
	SELECT @fieldId = Field_Id from User_Defined_Fields_List_Master where List_Item_Id = @elementToRemove

    SELECT value AS widgetData
    INTO #tblWidgets
    FROM OPENJSON(@appJson, '$.learnerLandingPage.default.widgets');

	SELECT JSON_Value(widgetData, '$.componentId') as Id, JSON_QUERY(widgetData, CONCAT('$.udfAssociations."', @fieldId ,'"')) as udfAssociations into #tbludfmapping FROM #tblWidgets

	-- Update the table to remove specified list item from all arrays in the udfAssociations column
	UPDATE #tbludfmapping
	SET udfAssociations = (
		SELECT JSON_QUERY('[' + STRING_AGG(CONCAT('"',value, '"'), ',') + ']')
		FROM OPENJSON(udfAssociations)
		WHERE value <> CAST(@elementToRemove as NVARCHAR)
	)
	WHERE CHARINDEX(CAST(@elementToRemove as NVARCHAR), udfAssociations) > 0;

	-- Update the widget json
	update t
	SET widgetData = JSON_MODIFY(widgetData, CONCAT('$.udfAssociations."', @fieldId ,'"'), JSON_QUERY(m.udfAssociations))
	FROM #tblWidgets t JOIN #tbludfmapping m on JSON_VALUE(t.widgetData, '$.componentId') = m.Id
	Where CHARINDEX(CAST(@fieldId as VARCHAR(MAX)), t.widgetData) > 0;

	SET @updatedJson = (SELECT JSON_QUERY('['+ STRING_AGG(widgetData,',')+']') FROM #tblWidgets)

	-- Update Application setting
	UPDATE Application_Settings
	SET Setting_Value = JSON_MODIFY(@appJson, '$.learnerLandingPage.default.widgets', JSON_QUERY(@updatedJson))
	WHERE Setting_Id = @appSettingId

END

END
---- End of Script 8


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[UpdateUdfAssociationSettingOnUdfDeletion]
    @fieldId INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @appSettingId INT = 34;
    DECLARE @appJson NVARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = @appSettingId);
    DECLARE @updatedJson NVARCHAR(MAX);

    IF ISJSON(JSON_QUERY(@appJson, '$.learnerLandingPage.default.widgets')) > 0
    BEGIN
        DECLARE @tblWidgets TABLE (
            widgetData NVARCHAR(MAX)
        );

        INSERT INTO @tblWidgets (widgetData)
        SELECT value
        FROM OPENJSON(@appJson, '$.learnerLandingPage.default.widgets');

        UPDATE @tblWidgets
        SET widgetData = JSON_MODIFY(widgetData, CONCAT('$.udfAssociations."', CAST(@fieldId AS NVARCHAR(MAX)), '"'), NULL);

        SET @updatedJson = (
            SELECT JSON_QUERY('[' + STRING_AGG(widgetData, ',') + ']') 
            FROM @tblWidgets
        );

        UPDATE Application_Settings
        SET Setting_Value = JSON_MODIFY(@appJson, '$.learnerLandingPage.default.widgets', JSON_QUERY(@updatedJson))
        WHERE Setting_Id = @appSettingId;
    END
END
GO
---- End of Script 9



IF EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 42 AND ISJSON(Setting_Value) = 1 AND JSON_QUERY(Setting_Value, '$.lxpConfigurations') IS NULL)
BEGIN
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.lxpConfigurations', JSON_QUERY(N'{
        "isEnabled": false,
        "defaults": {
            "baseLearningHours": 10,
            "isAssessmentsEnabled": true,
            "recommendationConfig": {
                "artifactCount": 10,
                "moduleCount": 10
            }
        },
        "addOns": {
            "skillsArchitect": {
                "isEnabled": false
            }
        }
    }'))
    WHERE Setting_Id = 42
END
GO


ALTER TABLE User_Skill_Progress
ADD CONSTRAINT DF_User_Skill_Progress_Id
DEFAULT NEWID() FOR Id;
GO

ALTER TABLE User_Skill_Progress
DROP CONSTRAINT UC_Skill_User_Proficiency
GO
---- End of Script 10


-- ;WITH widgets AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
--     WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'learningProgressIndicator'
--     ORDER BY JSON_VALUE(w.value, '$.componentId')
-- )
-- UPDATE widgets
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].isSkillAssessmentCompletionEnabled', CAST(0 AS BIT))
-- GO

-- ;WITH widgets AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
--     WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'myReportees'
--     ORDER BY JSON_VALUE(w.value, '$.componentId')
-- )
-- UPDATE widgets
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].showRoleScore', CAST(0 AS BIT))
-- GO

-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.careerProgressionConfiguration.isEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO

-- ;WITH widgets AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
--     WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'personalizedSkillsView'
--     ORDER BY JSON_VALUE(w.value, '$.componentId')
-- )
-- UPDATE widgets
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].isRoleScoreAnalyticsEnabled', CAST(0 AS BIT))
-- GO

-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.webEntitlements.isAdaptiveJourneyEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 33
-- GO


-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.skillAssessmentConfiguration.isEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO

-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.performanceVsPotentialConfiguration.isEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO


-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.skillimpactdashboard.enabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO


-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.peopleEvaluationConfiguration.allowSkillBasedFeebackCreation', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO

-- ;WITH adminReports AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') a
--     WHERE Setting_Id = 48 AND JSON_VALUE(a.value, '$.reportId') = 'skillscoreheatmap'
-- )
-- UPDATE adminReports
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.adminReportItems[' + adminReports.[key] + '].enabled', CAST(0 AS BIT))
-- GO

-- ;WITH adminReports AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') a
--     WHERE Setting_Id = 48 AND JSON_VALUE(a.value, '$.reportId') = 'personalizedJourneyReport'
-- )
-- UPDATE adminReports
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.adminReportItems[' + adminReports.[key] + '].enabled', CAST(0 AS BIT))
-- GO
---- End of Script 11


DECLARE @isSKillAssessmentCompEnabled BIT = (
    SELECT 
        1
    FROM application_settings 
    CROSS APPLY openjson(JSON_QUERY(setting_value, '$.clientProducts'))
    WHERE Setting_Id = 42 AND [value] = 'lxppro'
);

;WITH widgets AS
(
    SELECT 
        TOP 1
        *
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
    WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'learningProgressIndicator'
    ORDER BY JSON_VALUE(w.value, '$.componentId')
)
UPDATE widgets
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].isSkillAssessmentCompletionEnabled', @isSKillAssessmentCompEnabled)
GO

UPDATE Application_Settings
SET Setting_value = JSON_MODIFY(Setting_Value, '$.peopleEvaluationConfiguration.allowSkillBasedFeebackCreation', dbo.IsLxpClient())
WHERE Setting_Id = 42
GO

;WITH widgets AS
(
    SELECT 
        TOP 1
        *
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
    WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'myReportees'
    ORDER BY JSON_VALUE(w.value, '$.componentId')
)
UPDATE widgets
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].showRoleScore', CAST(1 AS BIT))
GO
---- End of Script 12


GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[Custom_Email_Notification]') AND type in (N'U'))
BEGIN
    CREATE TABLE Custom_Email_Notification (
        Id UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
        Module_Id INT NOT NULL UNIQUE FOREIGN KEY REFERENCES Modules(Module_ID),
        Created_On DATETIME DEFAULT (GETUTCDATE()),
        Recipient NVARCHAR(500),
        Subject NVARCHAR(650),
        Body NVARCHAR(MAX),
        Trigger_Frequency NVARCHAR(1000),
        Language NVARCHAR(10),
        Is_Enabled BIT,
        Updated_On DATETIME DEFAULT (GETUTCDATE()),
        Created_By INT FOREIGN KEY REFERENCES Users(User_Id),
        Meta_data NVARCHAR(1000)
    );
END;
GO
---- End of Script 13


CREATE TABLE IF NOT EXISTS Custom_Email_Notification (
    Id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    Module_Id INT NOT NULL UNIQUE,
    Created_On TIMESTAMP  DEFAULT (current_timestamp AT TIME ZONE 'UTC'),
    Recipient JSONB,
    Subject VARCHAR(650),
    Body TEXT,
    Trigger_Frequency JSONB,
    Language VARCHAR(10),
    Is_Enabled BOOLEAN,
    Updated_On TIMESTAMP  DEFAULT (current_timestamp AT TIME ZONE 'UTC'),
    Created_By INT,
    Meta_data JSONB,
	Tenant_id character varying(100) COLLATE pg_catalog."default"

);
---- End of Script 14


IF EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 53)
BEGIN
    UPDATE Constants_Notification_Types
    SET Notification_Text = 'A reminder to complete the survey named - {0}.'
    WHERE Notification_Type_Id = 53;
END
Go
---- End of Script 15


IF EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 52)
BEGIN
    UPDATE Constants_Notification_Types
    SET Notification_Text = 'A reminder to complete the survey named - {0}. The due date to complete this is {1}.'
    WHERE Notification_Type_Id = 52;
END
Go
---- End of Script 16


DECLARE @settingId INT = 42;

IF EXISTS (
    SELECT 1
    FROM Application_settings
    WHERE Setting_Id = @settingId
    AND JSON_VALUE(Setting_Value, '$.universalFeedbackConfiguration') IS NOT NULL
)
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.universalFeedbackConfiguration.applicableContext',
        JSON_QUERY('{"1":true,"2":true,"3":true}')
    )
    WHERE Setting_Id = @settingId;
END
ELSE
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.universalFeedbackConfiguration',
        JSON_QUERY('{"enabled": false, "applicableContext":{"1":true,"2":true,"3":true}}')
    )
    WHERE Setting_Id = @settingId;
END

GO
---- End of Script 17


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.GetCurrentSkillProficiencyLevelForLXP(@assessmentScore DECIMAL(18,2))         
RETURNS INT 
AS          
BEGIN   

	DECLARE @computedProf INT = 0;

    IF @assessmentScore >= 90
    BEGIN 
        SET @computedProf = 5
    END
    ELSE IF @assessmentScore >= 70
    BEGIN 
        SET @computedProf = 4
    END
    ELSE IF @assessmentScore >= 50
    BEGIN 
        SET @computedProf = 3
    END
    ELSE IF @assessmentScore >= 30
    BEGIN 
        SET @computedProf = 2
    END
    ELSE IF @assessmentScore >= 10
    BEGIN 
        SET @computedProf = 1
    END

    RETURN @computedProf;
END
GO
---- End of Script 1


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.GetTargetLearningHoursForLXP(@assessmentScore DECIMAL(18,2))         
RETURNS DECIMAL(18,2)         
AS          
BEGIN   
    DECLARE @baseLearningHours INT = (
        SELECT 
            JSON_VALUE(Setting_Value, '$.lxpConfigurations.defaults.baseLearningHours') 
        FROM Application_Settings 
        WHERE Setting_Id = 42 AND ISJSON(Setting_Value) = 1
    );
    DECLARE @currentProficiencyLevel INT = (SELECT dbo.GetCurrentSkillProficiencyLevelForLXP(@assessmentScore));

	DECLARE @targetLearningHours DECIMAL(18,2) = NULL;

    IF @currentProficiencyLevel = 0
    BEGIN 
        SET @targetLearningHours = ((10 - @assessmentScore) / 10.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 1
    BEGIN 
        SET @targetLearningHours = ((30 - @assessmentScore) / 20.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 2
    BEGIN 
        SET @targetLearningHours = ((50 - @assessmentScore) / 20.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 3
    BEGIN 
        SET @targetLearningHours = ((70 - @assessmentScore) / 20.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 4
    BEGIN 
        SET @targetLearningHours = ((90 - @assessmentScore) / 20.0) * @baseLearningHours
    END

    RETURN @targetLearningHours;
END
GO
---- End of Script 2


CREATE OR ALTER TRIGGER [dbo].[TrgAfterUpdated_Evaluation_Audience_Completion] ON [dbo].[Evaluation_Audiences]
FOR UPDATE
AS
IF UPDATE(Evaluation_Status)
BEGIN
  DECLARE @evaluationId INT;
  DECLARE @evaluationRunId INT;
  DECLARE @evaluatorUserId INT;
  DECLARE @evaluationQuestionId INT;
  DECLARE @externalQuestionId NVARCHAR(100);
  DECLARE @points INT;
  DECLARE @yesOrNo BIT;
  DECLARE @choice NVARCHAR(MAX);
  DECLARE @EVALUATION_TYPE__MODULE INT = 1,
          @EVALUATION_TYPE__360 INT = 2,
          @EVALUATION_TYPE__STANDALONE INT = 3,
          @EVALUATION_TYPE__OJT INT = 5;
  DECLARE @AGGREGATION_TYPE__COUNT INT = 1,
      @AGGREGATION_TYPE__SUM INT = 2,
      @AGGREGATION_TYPE__AVG INT = 3;

  DECLARE evaluation_responses_cursor CURSOR LOCAL FOR
  SELECT
    ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, ER.External_Question_Id, ER.Points,
    ER.Yes_Or_No, ER.Choice
  FROM INSERTED EA
  JOIN DELETED DEA
    ON EA.Evaluation_Audience_Id = DEA.Evaluation_Audience_Id
  JOIN Evaluations E
    ON E.Evaluation_Id = EA.Evaluation_Id
  JOIN Evaluation_Responses ER
    ON ER.Evaluation_Id = EA.Evaluation_Id
    AND ER.Evaluation_Run_Id = EA.Evaluation_Run_Id
    AND ER.Evaluator_User_Id = EA.Evaluator_User_Id
  WHERE
    -- including OJT type also to support partial save
    -- including 360 feedback for lxp essentials(only for proficiency scale questions)
    (E.Evaluation_Type = @EVALUATION_TYPE__OJT
      AND EA.Evaluation_Status = 7 AND DEA.Evaluation_Status <> 7)
    OR (E.Evaluation_Type IN (@EVALUATION_TYPE__MODULE, @EVALUATION_TYPE__STANDALONE)
      AND EA.Evaluation_Status = 1 AND DEA.Evaluation_Status <> 1)
    OR (E.Evaluation_Type = @EVALUATION_TYPE__360
      AND EA.Evaluation_Status = 1 AND DEA.Evaluation_Status <> 1
      AND EXISTS (SELECT 1 FROM [dbo].[Evaluation_Questions]
        WHERE Evaluation_Question_Type = 3 AND Evaluation_Question_Sub_Type = 10))


  OPEN evaluation_responses_cursor
  FETCH NEXT FROM evaluation_responses_cursor
    INTO @evaluationId, @evaluationRunId, @evaluatorUserId, @evaluationQuestionId, @externalQuestionId, @points, @yesOrNo, @choice

  WHILE @@FETCH_STATUS = 0
  BEGIN
    DECLARE @count INT = NULL
    DECLARE @sum DECIMAL = NULL
    DECLARE @choices NVARCHAR(MAX) = NULL
    DECLARE @questionType INT = NULL

    SELECT @questionType = Evaluation_Question_Type
    FROM Evaluation_Questions
    WHERE Evaluation_Id = @evaluationId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)

    -- Count Aggregation for NULL
    UPDATE Evaluation_Aggregations
      SET Updated_On = GETUTCDATE(),
      @count = ISNULL(Aggregation_Value,0) + 1,
      Aggregation_Value = ISNULL(Aggregation_Value,0) + 1
    WHERE
    Evaluation_Id  = @evaluationId
    AND Evaluation_Run_Id IS NULL
    AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
    AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
    AND Aggregation_Type = @AGGREGATION_TYPE__COUNT

    -- SUM Aggregation  for NULL
    UPDATE Evaluation_Aggregations
      SET Updated_On = GETUTCDATE(),
      @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),
      Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0)
    WHERE
    Evaluation_Id  = @evaluationId
    AND Evaluation_Run_Id IS NULL
    AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
    AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
    AND Aggregation_Type = @AGGREGATION_TYPE__SUM

    -- AVG Aggregation for NULL
    UPDATE Evaluation_Aggregations
      SET Updated_On = GETUTCDATE(),
      Aggregation_Value = CASE WHEN @count <> 0 THEN  @sum/@count ELSE 0 END
    WHERE
    Evaluation_Id  = @evaluationId
    AND Evaluation_Run_Id IS NULL
    AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
    AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
    AND Aggregation_Type = @AGGREGATION_TYPE__AVG

    IF @evaluationRunId IS NOT NULL
    BEGIN
      -- Count Aggregation
      UPDATE Evaluation_Aggregations
        SET Updated_On = GETUTCDATE(),
        @count = ISNULL(Aggregation_Value,0) + 1,
        Aggregation_Value = ISNULL(Aggregation_Value,0) + 1
      WHERE
      Evaluation_Id  = @evaluationId
      AND Evaluation_Run_Id = @evaluationRunId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type = @AGGREGATION_TYPE__COUNT

      -- SUM Aggregation
      UPDATE Evaluation_Aggregations
        SET Updated_On = GETUTCDATE(),
        @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),
        Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0)
      WHERE
      Evaluation_Id  = @evaluationId
      AND Evaluation_Run_Id = @evaluationRunId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type = @AGGREGATION_TYPE__SUM

      -- AVG Aggregation
      UPDATE Evaluation_Aggregations
        SET Updated_On = GETUTCDATE(),
        Aggregation_Value = CASE WHEN @count <> 0 THEN  @sum/@count ELSE 0 END
      WHERE
      Evaluation_Id = @evaluationId
      AND Evaluation_Run_Id = @evaluationRunId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type = @AGGREGATION_TYPE__AVG

    END

    -- Updating Choices for COUNT
    IF @questionType = 1
    BEGIN
      UPDATE Evaluation_Aggregations
        SET Choices =
        (
          SELECT [label],
            CASE
              WHEN [label] = CAST(@points AS VARCHAR(5)) THEN aggregateValue + 1
              ELSE aggregateValue
            END AS aggregateValue
          FROM OPENJSON(Choices)
          WITH
          (
            [label] NVARCHAR(200) '$.label',
            aggregateValue DECIMAL '$.aggregateValue'
          )
          FOR JSON PATH
        ),
        Updated_On = GETUTCDATE()
      WHERE
      Evaluation_Id = @evaluationId
      AND (Evaluation_Run_Id = @evaluationRunId OR Evaluation_Run_Id IS NULL)
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)
    END
    ELSE IF @questionType = 2
    BEGIN
      UPDATE Evaluation_Aggregations
        SET Choices =
        (
          SELECT [label],
            CASE
              WHEN [label] = 'yes' AND @yesOrNo = 1 THEN aggregateValue + 1
              WHEN [label] = 'no' AND @yesOrNo = 0 THEN aggregateValue + 1
              ELSE aggregateValue
            END AS aggregateValue
          FROM OPENJSON(Choices)
          WITH
          (
            [label] NVARCHAR(200) '$.label',
            aggregateValue DECIMAL '$.aggregateValue'
          )
          FOR JSON PATH
        ),
        Updated_On = GETUTCDATE()
      WHERE
      Evaluation_Id = @evaluationId
      AND (Evaluation_Run_Id = @evaluationRunId OR Evaluation_Run_Id IS NULL)
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)
    END
    ELSE IF @questionType = 3
    BEGIN
      UPDATE Evaluation_Aggregations
          SET Choices =
          (
            SELECT [label],
              CASE
              WHEN [label] = @choice
                OR
                ( ISJSON(@choice) = 1
                  AND
                  EXISTS
                  ( SELECT [value]
                    FROM OPENJSON(@choice)
                    WHERE [value] = [label]
                  )
                )
              THEN aggregateValue + 1
              ELSE aggregateValue
              END AS aggregateValue
            FROM OPENJSON(Choices)
            WITH
            (
              [label] NVARCHAR(300) '$.label',
              aggregateValue DECIMAL '$.aggregateValue'
            )
            FOR JSON PATH
          ),
        Updated_On = GETUTCDATE()
        WHERE
        Evaluation_Id = @evaluationId
        AND (Evaluation_Run_Id = @evaluationRunId OR Evaluation_Run_Id IS NULL)
        AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
        AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
        AND Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)
    END

    FETCH NEXT FROM evaluation_responses_cursor
      INTO @evaluationId, @evaluationRunId, @evaluatorUserId, @evaluationQuestionId, @externalQuestionId, @points, @yesOrNo, @choice
  END

  CLOSE evaluation_responses_cursor
  DEALLOCATE evaluation_responses_cursor
END
GO
---- End of Script 3


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModule]
 @moduleId INT
AS  
BEGIN 
	BEGIN TRY      
	 BEGIN TRANSACTION      
	 	--ModuleState
		DECLARE @moduleState_DRAFT INT = 1

		--ModuleType
		DECLARE @moduleType_LIVE INT = 2
		DECLARE @moduleType_CLASSROOM INT = 4

		--UserCertificateTypes
		DECLARE @UserCertificateTypes_INTERNAL_MODULE INT = 1

		DECLARE @moduleActivityIds NVARCHAR(MAX) = ''
		DECLARE @canDeleteLearnerAnalytics BIT = 0
		DECLARE @moduleReopened BIT
		DECLARE @moduleType INT
		DECLARE @moduleState INT

		SELECT @moduleType = Module_Type,
			   @moduleState = Module_State, 
			   @moduleReopened = CASE WHEN Module_Metadata IS NOT NULL AND ISJSON(Module_Metadata) > 0 THEN CAST(ISNULL(JSON_VALUE(Module_Metadata,'$.isReopened'),0) AS BIT) 
									  ELSE 0  END 
		FROM Modules WHERE Module_ID  = @moduleId

		DECLARE @str_moduleId NVARCHAR(20) 
		SET @str_moduleId = CAST(@moduleId AS NVARCHAR(20))

		DECLARE @whereConditionForModule_Id NVARCHAR(MAX)      
		SET @whereConditionForModule_Id = 'WHERE Module_Id = ' + @str_moduleId
				
		DECLARE @whereConditionForCertificate_Id NVARCHAR(MAX)      
		SET @whereConditionForCertificate_Id ='WHERE Certificate_Type = '+ CAST(@UserCertificateTypes_INTERNAL_MODULE AS NVARCHAR(20)) +' AND Certificate_Entity_Id = ' + @str_moduleId

		EXEC InsertToDeletedTable 'Module_Tag_Mapping',@whereConditionForModule_Id;      
		DELETE FROM Module_Tag_Mapping WHERE Module_Id = @moduleId

		EXEC InsertToDeletedTable 'Module_User_Defined_Field_Associations',@whereConditionForModule_Id;      
		DELETE FROM Module_User_Defined_Field_Associations WHERE Module_Id = @moduleId	

		EXEC [DeleteModuleDependencies] @moduleId
		IF(@moduleState <> @moduleState_DRAFT OR @moduleReopened = 1 OR @moduleType IN (@moduleType_LIVE, @moduleType_CLASSROOM))
		BEGIN 
			EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForModule_Id;      
			DELETE FROM Module_Audiences WHERE Module_Id = @moduleId
		END

		-- Related Activities for the Module
		SET @moduleActivityIds =
				(
					SELECT DISTINCT STRING_AGG( Activities.Activity_ID,',') FROM Activities INNER JOIN Module_Activities_Mapping 
					ON Activities.Activity_ID = Module_Activities_Mapping.Activity_ID AND Module_Activities_Mapping.Module_ID = @moduleId
				)	 
	
		IF(@moduleActivityIds IS NOT NULL AND @moduleActivityIds <> '')
		BEGIN
			EXEC [DeleteModuleActivities] @moduleActivityIds
		END

		EXEC [DeleteModuleBuzzPosts] @moduleId

		EXEC [DeleteModuleJourneys] @moduleId

		EXEC [DeleteModuleEvaluations] @moduleId

		EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForCertificate_Id;
		DELETE from User_Certificates WHERE Certificate_Type = @UserCertificateTypes_INTERNAL_MODULE AND Certificate_Entity_Id = @moduleId

		--Delete notification mapped to the module
		DELETE FROM Custom_Email_Notification WHERE Module_Id = @moduleId

		EXEC [UpdateCoachingProgress] null,@moduleId, null, 1/*For deleteModule - only ModuleId is required*/

		--Reduce the module count in skills table
		UPDATE SKILLS SET Skill_Modules_Count = Skill_Modules_Count - 1 FROM SKILLS INNER JOIN Modules 
		ON SKILLS.Skill_ID = Modules.Skill_ID WHERE Modules.Module_ID = @moduleId

		EXEC InsertToDeletedTable 'Modules',@whereConditionForModule_Id;
		DELETE from Modules Where Module_Id= @moduleId

	 COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH
END

GO
---- End of Script 4


CREATE OR ALTER FUNCTION dbo.CalculateAssessmentScoreForSkillBasedEvaluation (@score FLOAT)
RETURNS FLOAT
AS
BEGIN
    DECLARE @assessmentScore FLOAT;

    SET @assessmentScore =
        CASE
            WHEN @score BETWEEN 0 AND 0.9 THEN @score * 10
            WHEN @score BETWEEN 1.0 AND 1.9 THEN 10 + (@score - 1.0) * 20
            WHEN @score BETWEEN 2.0 AND 2.9 THEN 30 + (@score - 2.0) * 20
            WHEN @score BETWEEN 3.0 AND 3.9 THEN 50 + (@score - 3.0) * 20
            ELSE 70 + (@score - 4.0) * 20
        END;

    RETURN @assessmentScore;
END;
---- End of Script 5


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
			u.Display_Name AS UserName,
			u.Profile_Pic AS ProfilePic,
			mat.MaxAttemptNumber,
			ma.Published_On AS EnrolledOn
		FROM Users u
		JOIN Assignment_Participants ap ON ap.Participant_User_Id =  u.User_id
		'+ IIF(@allowedUserIdsForAdminAccessCount > 0,N' JOIN #tblAllowedUserIds aui ON ap.Participant_User_Id = aui.User_Id ',' ') +'
		JOIN MaxAttempts mat ON mat.Participant_User_Id = ap.Participant_User_Id
		JOIN Module_Audiences ma ON ma.Module_Id = '+ CAST(@moduleId AS NVARCHAR(20)) +' AND ap.Participant_User_Id = ma.User_Id
		OUTER APPLY OPENJSON(ap.Participant_Metadata) 
		WITH
		(
			evaluatorId INT,
			isEvaluated BIT
		) Evaluator
		WHERE ap.Assignment_id = '+ CAST(@AssignmentId AS NVARCHAR(20)) +'
		AND ap.Participant_Status > 1
		AND ISJSON(ap.Participant_Metadata) = 1
		AND Evaluator.evaluatorId = '+ CAST(@evaluatorId AS NVARCHAR(20)) +'
		'+ IIF( @byUser = 1 , ' AND Evaluator.isEvaluated = 0  ', '  ')+''  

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
		IF(@searchText!='')
		BEGIN
			IF (1 = ISNULL(@ColumnEncryptionEnabled,0))
				SET @searchQuery=' where userName = '+@searchTextEncrypted+''
			ELSE
				SET @searchQuery=' where userName like ''%'+@searchText+'%'' '
		END
		EXEC
		('
			SELECT COUNT(userId) 
			FROM #tblByUsersMapping 
			'+@searchQuery+'
			SELECT 
				userId, UserName, ProfilePic, ReattemptCount, EnrolledOn as enrolledOn, CompletionStatus 
			FROM #tblByUsersMapping'
			+ @searchQuery 
			+ @sortQuery 
			+ @offsetQuery
		)
	END
	ELSE 
	BEGIN
		IF(@searchText!='')
		BEGIN
			SET @searchQuery=' where questionName like ''%'+@searchText+'%'' '
		END
		EXEC
		('
			SELECT 
				COUNT(questionId) 
			FROM #tblByQuestionMapping '
			+@searchQuery+'
			SELECT
				questionId, questionName, learnerAttempted, reporteesEvaluated
			FROM #tblByQuestionMapping'
			+ @searchQuery 
			+ @sortQuery 
			+ @offsetQuery
		)
	END
END
GO
---- End of Script 6


/****** Object:  StoredProcedure [dbo].[DeleteUserDefinedField]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[DeleteUserDefinedField]
GO
/****** Object:  StoredProcedure [dbo].[DeleteUserDefinedField]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO
CREATE   PROCEDURE [dbo].[DeleteUserDefinedField]
	@fieldId INT
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION

		DECLARE @whereCondition NVARCHAR(MAX)
		SET @whereCondition = 'Where Field_Id = ' + CAST(@fieldId AS VARCHAR(20))
		
		EXEC InsertToDeletedTable 'Module_User_Defined_Field_Associations',@whereCondition
		DELETE FROM Module_User_Defined_Field_Associations Where Field_Id = @fieldId

		EXEC InsertToDeletedTable 'UDFS_Mapping_Field_Value_Associations',@whereCondition
		DELETE FROM UDFS_Mapping_Field_Value_Associations Where Field_Id = @fieldId

		EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereCondition
		DELETE FROM Admin_User_Data_Access_Restrictions Where Field_Id = @fieldId

		EXEC InsertToDeletedTable 'User_Defined_Fields_List_Master',@whereCondition
		DELETE FROM User_Defined_Fields_List_Master Where Field_Id = @fieldId

		EXEC InsertToDeletedTable 'User_Meta_Data',@whereCondition
		DELETE FROM User_Meta_Data Where Field_Id = @fieldId

		EXEC InsertToDeletedTable 'Organisation_Meta_Data_Definitions',@whereCondition
		DELETE FROM Organisation_Meta_Data_Definitions Where Field_Id = @fieldId

		EXEC UpdateUdfAssociationSettingOnUdfDeletion @fieldId
		
	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO
---- End of Script 7


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER  PROCEDURE [dbo].[UpdateUdfAssociationSettingForListDeletion]    
 @elementToRemove INT

AS  
      
BEGIN     

DECLARE @appSettingId INT = 34;
DECLARE @appJson NVARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = @appSettingId);
DECLARE @updatedJson NVARCHAR(MAX);
DECLARE @fieldId INT;

IF ISJSON(JSON_QUERY(@appJson, '$.learnerLandingPage.default.widgets')) > 0
BEGIN
    DROP TABLE IF EXISTS #tblWidgets;
	DROP TABLE IF EXISTS #tbludfmapping;
	
	SELECT @fieldId = Field_Id from User_Defined_Fields_List_Master where List_Item_Id = @elementToRemove

    SELECT value AS widgetData
    INTO #tblWidgets
    FROM OPENJSON(@appJson, '$.learnerLandingPage.default.widgets');

	SELECT JSON_Value(widgetData, '$.componentId') as Id, JSON_QUERY(widgetData, CONCAT('$.udfAssociations."', @fieldId ,'"')) as udfAssociations into #tbludfmapping FROM #tblWidgets

	-- Update the table to remove specified list item from all arrays in the udfAssociations column
	UPDATE #tbludfmapping
	SET udfAssociations = (
		SELECT JSON_QUERY('[' + STRING_AGG(CONCAT('"',value, '"'), ',') + ']')
		FROM OPENJSON(udfAssociations)
		WHERE value <> CAST(@elementToRemove as NVARCHAR)
	)
	WHERE CHARINDEX(CAST(@elementToRemove as NVARCHAR), udfAssociations) > 0;

	-- Update the widget json
	update t
	SET widgetData = JSON_MODIFY(widgetData, CONCAT('$.udfAssociations."', @fieldId ,'"'), JSON_QUERY(m.udfAssociations))
	FROM #tblWidgets t JOIN #tbludfmapping m on JSON_VALUE(t.widgetData, '$.componentId') = m.Id
	Where CHARINDEX(CAST(@fieldId as VARCHAR(MAX)), t.widgetData) > 0;

	SET @updatedJson = (SELECT JSON_QUERY('['+ STRING_AGG(widgetData,',')+']') FROM #tblWidgets)

	-- Update Application setting
	UPDATE Application_Settings
	SET Setting_Value = JSON_MODIFY(@appJson, '$.learnerLandingPage.default.widgets', JSON_QUERY(@updatedJson))
	WHERE Setting_Id = @appSettingId

END

END
---- End of Script 8


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[UpdateUdfAssociationSettingOnUdfDeletion]
    @fieldId INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @appSettingId INT = 34;
    DECLARE @appJson NVARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = @appSettingId);
    DECLARE @updatedJson NVARCHAR(MAX);

    IF ISJSON(JSON_QUERY(@appJson, '$.learnerLandingPage.default.widgets')) > 0
    BEGIN
        DECLARE @tblWidgets TABLE (
            widgetData NVARCHAR(MAX)
        );

        INSERT INTO @tblWidgets (widgetData)
        SELECT value
        FROM OPENJSON(@appJson, '$.learnerLandingPage.default.widgets');

        UPDATE @tblWidgets
        SET widgetData = JSON_MODIFY(widgetData, CONCAT('$.udfAssociations."', CAST(@fieldId AS NVARCHAR(MAX)), '"'), NULL);

        SET @updatedJson = (
            SELECT JSON_QUERY('[' + STRING_AGG(widgetData, ',') + ']') 
            FROM @tblWidgets
        );

        UPDATE Application_Settings
        SET Setting_Value = JSON_MODIFY(@appJson, '$.learnerLandingPage.default.widgets', JSON_QUERY(@updatedJson))
        WHERE Setting_Id = @appSettingId;
    END
END
GO
---- End of Script 9



IF EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 42 AND ISJSON(Setting_Value) = 1 AND JSON_QUERY(Setting_Value, '$.lxpConfigurations') IS NULL)
BEGIN
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.lxpConfigurations', JSON_QUERY(N'{
        "isEnabled": false,
        "defaults": {
            "baseLearningHours": 10,
            "isAssessmentsEnabled": true,
            "recommendationConfig": {
                "artifactCount": 10,
                "moduleCount": 10
            }
        },
        "addOns": {
            "skillsArchitect": {
                "isEnabled": false
            }
        }
    }'))
    WHERE Setting_Id = 42
END
GO


ALTER TABLE User_Skill_Progress
ADD CONSTRAINT DF_User_Skill_Progress_Id
DEFAULT NEWID() FOR Id;
GO

ALTER TABLE User_Skill_Progress
DROP CONSTRAINT UC_Skill_User_Proficiency
GO
---- End of Script 10


-- ;WITH widgets AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
--     WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'learningProgressIndicator'
--     ORDER BY JSON_VALUE(w.value, '$.componentId')
-- )
-- UPDATE widgets
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].isSkillAssessmentCompletionEnabled', CAST(0 AS BIT))
-- GO

-- ;WITH widgets AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
--     WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'myReportees'
--     ORDER BY JSON_VALUE(w.value, '$.componentId')
-- )
-- UPDATE widgets
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].showRoleScore', CAST(0 AS BIT))
-- GO

-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.careerProgressionConfiguration.isEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO

-- ;WITH widgets AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
--     WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'personalizedSkillsView'
--     ORDER BY JSON_VALUE(w.value, '$.componentId')
-- )
-- UPDATE widgets
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].isRoleScoreAnalyticsEnabled', CAST(0 AS BIT))
-- GO

-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.webEntitlements.isAdaptiveJourneyEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 33
-- GO


-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.skillAssessmentConfiguration.isEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO

-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.performanceVsPotentialConfiguration.isEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO


-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.skillimpactdashboard.enabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO


-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.peopleEvaluationConfiguration.allowSkillBasedFeebackCreation', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO

-- ;WITH adminReports AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') a
--     WHERE Setting_Id = 48 AND JSON_VALUE(a.value, '$.reportId') = 'skillscoreheatmap'
-- )
-- UPDATE adminReports
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.adminReportItems[' + adminReports.[key] + '].enabled', CAST(0 AS BIT))
-- GO

-- ;WITH adminReports AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') a
--     WHERE Setting_Id = 48 AND JSON_VALUE(a.value, '$.reportId') = 'personalizedJourneyReport'
-- )
-- UPDATE adminReports
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.adminReportItems[' + adminReports.[key] + '].enabled', CAST(0 AS BIT))
-- GO
---- End of Script 11


DECLARE @isSKillAssessmentCompEnabled BIT = (
    SELECT 
        1
    FROM application_settings 
    CROSS APPLY openjson(JSON_QUERY(setting_value, '$.clientProducts'))
    WHERE Setting_Id = 42 AND [value] = 'lxppro'
);

;WITH widgets AS
(
    SELECT 
        TOP 1
        *
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
    WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'learningProgressIndicator'
    ORDER BY JSON_VALUE(w.value, '$.componentId')
)
UPDATE widgets
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].isSkillAssessmentCompletionEnabled', @isSKillAssessmentCompEnabled)
GO

UPDATE Application_Settings
SET Setting_value = JSON_MODIFY(Setting_Value, '$.peopleEvaluationConfiguration.allowSkillBasedFeebackCreation', dbo.IsLxpClient())
WHERE Setting_Id = 42
GO

;WITH widgets AS
(
    SELECT 
        TOP 1
        *
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
    WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'myReportees'
    ORDER BY JSON_VALUE(w.value, '$.componentId')
)
UPDATE widgets
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].showRoleScore', CAST(1 AS BIT))
GO
---- End of Script 12


GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[Custom_Email_Notification]') AND type in (N'U'))
BEGIN
    CREATE TABLE Custom_Email_Notification (
        Id UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
        Module_Id INT NOT NULL UNIQUE FOREIGN KEY REFERENCES Modules(Module_ID),
        Created_On DATETIME DEFAULT (GETUTCDATE()),
        Recipient NVARCHAR(500),
        Subject NVARCHAR(650),
        Body NVARCHAR(MAX),
        Trigger_Frequency NVARCHAR(1000),
        Language NVARCHAR(10),
        Is_Enabled BIT,
        Updated_On DATETIME DEFAULT (GETUTCDATE()),
        Created_By INT FOREIGN KEY REFERENCES Users(User_Id),
        Meta_data NVARCHAR(1000)
    );
END;
GO
---- End of Script 13


CREATE TABLE IF NOT EXISTS Custom_Email_Notification (
    Id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    Module_Id INT NOT NULL UNIQUE,
    Created_On TIMESTAMP  DEFAULT (current_timestamp AT TIME ZONE 'UTC'),
    Recipient JSONB,
    Subject VARCHAR(650),
    Body TEXT,
    Trigger_Frequency JSONB,
    Language VARCHAR(10),
    Is_Enabled BOOLEAN,
    Updated_On TIMESTAMP  DEFAULT (current_timestamp AT TIME ZONE 'UTC'),
    Created_By INT,
    Meta_data JSONB,
	Tenant_id character varying(100) COLLATE pg_catalog."default"

);
---- End of Script 14


IF EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 53)
BEGIN
    UPDATE Constants_Notification_Types
    SET Notification_Text = 'A reminder to complete the survey named - {0}.'
    WHERE Notification_Type_Id = 53;
END
Go
---- End of Script 15


IF EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 52)
BEGIN
    UPDATE Constants_Notification_Types
    SET Notification_Text = 'A reminder to complete the survey named - {0}. The due date to complete this is {1}.'
    WHERE Notification_Type_Id = 52;
END
Go
---- End of Script 16


DECLARE @settingId INT = 42;

IF EXISTS (
    SELECT 1
    FROM Application_settings
    WHERE Setting_Id = @settingId
    AND JSON_VALUE(Setting_Value, '$.universalFeedbackConfiguration') IS NOT NULL
)
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.universalFeedbackConfiguration.applicableContext',
        JSON_QUERY('{"1":true,"2":true,"3":true}')
    )
    WHERE Setting_Id = @settingId;
END
ELSE
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.universalFeedbackConfiguration',
        JSON_QUERY('{"enabled": false, "applicableContext":{"1":true,"2":true,"3":true}}')
    )
    WHERE Setting_Id = @settingId;
END

GO
---- End of Script 17
