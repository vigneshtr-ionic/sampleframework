

/****** Object:  UserDefinedFunction [dbo].[SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill]    Script Date: 22/11/20 7:03:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER   FUNCTION [dbo].[SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill]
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
		    INNER JOIN Evaluation_Audiences s on s.Evaluation_Run_Id = r.Evaluation_Run_Id 
			AND s.Evaluatee_User_Id = r.Evaluatee_User_Id 
			AND s.Evaluation_Category = @EvaluationCategory
			AND s.Evaluation_Status = 1 
			WHERE Evaluation_Skill_Id = @skillId AND r.Evaluatee_User_Id=@userId           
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
		    INNER JOIN Evaluation_Audiences s on s.Evaluation_Run_Id = r.Evaluation_Run_Id 
			AND s.Evaluatee_User_Id = r.Evaluatee_User_Id 
			AND s.Evaluation_Category = @EvaluationCategory
			AND s.Evaluation_Status = 1
			WHERE Evaluation_Skill_Id = @skillId AND r.Evaluatee_User_Id=@userId           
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
                INNER JOIN @tblEvaluationQuestionsWithChoices c ON r.Evaluation_Question_Id = c.Evaluation_QuestionId AND ISJSON(r.Choice) = 1 AND LTRIM(RTRIM(JSON_VALUE(r.Choice, '$[0]'))) = LTRIM(RTRIM(c.label))			        
				INNER JOIN Evaluation_Audiences s on s.Evaluation_Run_Id = r.Evaluation_Run_Id 
				AND s.Evaluatee_User_Id = r.Evaluatee_User_Id
				AND s.Evaluation_Category = @EvaluationCategory 
				AND s.Evaluation_Status = 1
				WHERE Evaluation_Skill_Id = @SkillId   
				AND   r.Evaluatee_User_Id = @UserId   
				AND   c.Evaluation_Category = @evaluationCategory  
				AND (@EvaluationId = 0 OR r.Evaluation_Id = @EvaluationId)
				AND (@EvaluationRunId = 0 OR r.Evaluation_Run_Id = @EvaluationRunId)
		   ) AS t 
		) AS t1  
	)                
                     
    RETURN @appraisalScore * 100;          
                
END



GO
---- End of Script 1


CREATE OR ALTER FUNCTION dbo.GetEstimatedDurationOFLearnerPresentedBatches (
    @userId INT,
    @moduleId INT = 0,
    @fromTimePeriod DATETIME = NULL,
    @toTimePeriod DATETIME = NULL
)
RETURNS INT
AS
BEGIN
    DECLARE @totalTimeSpentInMins INT = 0;
    DECLARE @allSessionAttendanceImportant BIT = (
        SELECT CAST(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) 
        FROM Application_Settings 
        WHERE Setting_Id = 44
    );
    DECLARE @classroomModuleType INT = 4;
    DECLARE @batchCompletedStatus INT = 3;

    DECLARE @isTimePeriodFilterApplied BIT = CASE WHEN @fromTimePeriod IS NOT NULL AND @toTimePeriod IS NOT NULL THEN 1 ELSE 0 END;

    DECLARE @FilteredResults TABLE (
        sessionId INT NULL,
        batchId INT
    );

    DECLARE @batchIds TABLE (
        batchId INT
    );

    WITH FilteredBatches AS (
        SELECT mb.batch_Id
        FROM Module_batches mb
        JOIN Module_Audiences ma ON ma.module_id = mb.Module_Id AND ma.User_Id = @userId
        WHERE mb.batch_status = @batchCompletedStatus
        AND (@moduleId = 0 OR mb.Module_Id = @moduleId)
    ),
    ParsedLogs AS (
        SELECT ma.participation_log
        FROM Modules m
        JOIN Module_Audiences ma ON m.Module_ID = ma.Module_ID AND m.Module_Type = @classroomModuleType
        WHERE ma.user_id = @userId
        AND ISJSON(ma.participation_log) = 1
        AND (@moduleId = 0 OR ma.Module_ID = @moduleId)
    ),
    TopLevelSessions AS (
        SELECT 
            JSON_VALUE(session.value, '$.sessionId') AS sessionId,
            JSON_VALUE(pl.participation_log, '$.batchId') AS batchId
        FROM ParsedLogs pl
        CROSS APPLY OPENJSON(pl.participation_log, '$.sessionParticipationLog') AS session
        JOIN FilteredBatches fb ON fb.batch_Id = JSON_VALUE(pl.participation_log, '$.batchId')
        WHERE CAST(JSON_VALUE(session.value, '$.attendance') AS INT) = 0
    ),
    AdditionalSessions AS (
        SELECT 
            JSON_VALUE(subsession.value, '$.sessionId') AS sessionId,
            JSON_VALUE(additional.value, '$.batchId') AS batchId
        FROM ParsedLogs pl
        CROSS APPLY OPENJSON(pl.participation_log, '$.additionalParticipationLogs') AS additional
        CROSS APPLY OPENJSON(additional.value, '$.sessionParticipationLog') AS subsession
        JOIN FilteredBatches fb ON fb.batch_Id = JSON_VALUE(additional.value, '$.batchId')
        WHERE CAST(JSON_VALUE(subsession.value, '$.attendance') AS INT) = 0
    ),
    TopLevelEmptyAttendance AS (
        SELECT 
            NULL AS sessionId,
            JSON_VALUE(participation_log, '$.batchId') AS batchId
        FROM ParsedLogs
        JOIN FilteredBatches fb ON fb.batch_Id = JSON_VALUE(participation_log, '$.batchId')
        WHERE ISJSON(participation_log) = 1 AND CAST(JSON_VALUE(participation_log, '$.attendance') AS INT) = 0
        AND JSON_QUERY(participation_log, '$.sessionParticipationLog') = '[]'
    ),
    AdditionalEmptyAttendance AS (
        SELECT 
            NULL AS sessionId,
            JSON_VALUE(additional.value, '$.batchId') AS batchId
        FROM ParsedLogs
        CROSS APPLY OPENJSON(participation_log, '$.additionalParticipationLogs') AS additional
        JOIN FilteredBatches fb ON fb.batch_Id = JSON_VALUE(additional.value, '$.batchId')
        WHERE ISJSON(additional.value) = 1
        AND CAST(JSON_VALUE(additional.value, '$.attendance') AS INT) = 0
        AND JSON_QUERY(additional.value, '$.sessionParticipationLog') = '[]'
    )

    INSERT INTO @FilteredResults (sessionId, batchId)
    SELECT * FROM TopLevelSessions
    UNION
    SELECT * FROM AdditionalSessions
    UNION
    SELECT * FROM TopLevelEmptyAttendance
    UNION
    SELECT * FROM AdditionalEmptyAttendance;

    IF @allSessionAttendanceImportant = 1
    BEGIN
        WITH SessionCounts AS (
            SELECT 
                batchId,
                COUNT(sessionId) AS sessionCount
            FROM @FilteredResults
            GROUP BY batchId
        )
        INSERT INTO @batchIds (batchId)
        SELECT sc.batchId
        FROM SessionCounts sc
        JOIN Batch_Sessions bs ON bs.Batch_Id = sc.batchId
        GROUP BY sc.batchId
        HAVING COUNT(bs.Module_SessionRecord_Id) = (
            SELECT sessionCount FROM SessionCounts WHERE batchId = sc.batchId
        )
        UNION ALL
		SELECT batchId
		FROM @FilteredResults
		GROUP BY batchId
		HAVING COUNT(sessionId) = 0;
    END

    IF @allSessionAttendanceImportant = 0 
    BEGIN
        INSERT INTO @batchIds (batchId)
        SELECT DISTINCT batchId
        FROM @FilteredResults
    END

    SELECT @totalTimeSpentInMins = COALESCE(SUM(timeSpent), 0)
    FROM (
        SELECT 
            mb.batch_Id,
            CASE 
                WHEN COUNT(bs.Module_SessionRecord_Id) = 0 THEN 
                    COALESCE(DATEDIFF(MINUTE, mb.Batch_Start_Date, mb.Batch_End_Date), 0)
                ELSE 0
            END AS timeSpent
        FROM @batchIds fr
        JOIN Module_batches mb ON fr.batchId = mb.Batch_Id
        LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id
        WHERE (@isTimePeriodFilterApplied = 0 
			OR (mb.Batch_End_Date >= @fromTimePeriod and mb.Batch_End_Date <= @toTimePeriod)
			OR (bs.Session_End_Date >= @fromTimePeriod and bs.Session_End_Date <= @toTimePeriod))
        GROUP BY mb.batch_Id, mb.Batch_Start_Date, mb.Batch_End_Date
        
        UNION ALL
        
        SELECT 
            mb.batch_Id,
            CASE 
                WHEN COUNT(bs.Module_SessionRecord_Id) > 0 THEN 
                    SUM(DATEDIFF(MINUTE, bs.Session_Start_Date, bs.Session_End_Date))
                ELSE 0
            END AS timeSpent
        FROM @batchIds fr
        JOIN Module_batches mb ON fr.batchId = mb.Batch_Id
        LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id
        WHERE (@isTimePeriodFilterApplied = 0 
			OR (mb.Batch_End_Date >= @fromTimePeriod and mb.Batch_End_Date <= @toTimePeriod)
			OR (bs.Session_End_Date >= @fromTimePeriod and bs.Session_End_Date <= @toTimePeriod))
        GROUP BY mb.batch_Id
    ) AS combined;

    RETURN @totalTimeSpentInMins;
END
GO
---- End of Script 2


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
	@totalUserCount INT = 0 OUTPUT,
	@identityResultType INT = 0,
    @assessmentResultType INT = 0,
	@searchStringForEncryption NVARCHAR (150)=NULL
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblFilterQuizUserIds
--DROP TABLE IF EXISTS #tblIltBatchDetails
 DECLARE @ColumnEncrytpionEnabled AS BIT;
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
    CREATE TABLE #tblQuizIds (
        quizId INT
    );
    IF (@quizIds IS NOT NULL
        AND LEN(@quizIds) > 0)
        BEGIN
            INSERT INTO #tblQuizIds
            SELECT value
            FROM   string_split (@quizIds, ',');
        END
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @FilterQuery AS NVARCHAR (MAX);
    SET @FilterQuery = '';
    DECLARE @ColumnName AS NVARCHAR (MAX);
    DECLARE @TableColumns AS NVARCHAR (MAX);
    DECLARE @isIltQuizActivity AS INT;
    DECLARE @quizQuestionsCount AS NVARCHAR (MAX);
	SET @quizQuestionsCount = (SELECT top 1 JSON_VALUE(Quiz_MetaData, '$.questionCount') FROM quizzes q join #tblQuizIds tq 
                            on tq.quizId = q.quiz_Id
                            WHERE Quiz_MetaData <> '' AND ISJSON(ISNULL(Quiz_MetaData,'{}')) = 1)
    SELECT @ColumnName = ISNULL(@ColumnName + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    CREATE TABLE #tblUserDetails (
        User_Id     INT,
        User_Status INT
    );
    CREATE TABLE #tblAllowedUserIds (
        userId INT
    );
    CREATE TABLE #tblFilterQuizUserIds (
        quizId INT,
        userId INT
    );
    CREATE TABLE #tblIltBatchDetails (
        UserId         INT            ,
        batchName      NVARCHAR (1000),
        instructorName NVARCHAR (MAX) 
    );
    IF EXISTS (SELECT Mapping_Type
               FROM   #tblQuizIds AS qid
                      INNER JOIN
                      Module_Activities_Mapping AS mam
                      ON mam.Activity_ID = qid.quizId
                         AND Mapping_Type IN (1, 2, 3))
        BEGIN
            SET @isIltQuizActivity = 1;
            IF @ColumnEncrytpionEnabled = 1
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     NULL AS instructorName
            FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
                     INNER JOIN
                     Module_Batches AS mb
                     ON mb.Module_Id = mam.Module_ID AND TRY_CAST(JSON_VALUE(ISNULL(NULLIF(Batch_MetaData,''''),''{}''),''$.isNominationBatch'') AS BIT) = 0
                     INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name;';
            ELSE
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     STRING_AGG(u.Display_Name, '', '') AS instructorName
            FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
                     INNER JOIN
                     Module_Batches AS mb
                     ON mb.Module_Id = mam.Module_ID AND TRY_CAST(JSON_VALUE(ISNULL(NULLIF(Batch_MetaData,''''),''{}''),''$.isNominationBatch'') AS BIT) = 0
                     INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name;';
            EXECUTE (@Query);
        END
    INSERT INTO #tblAllowedUserIds
    SELECT User_Id
    FROM   dbo.GetAllowedUserIdsForAdminAccess(@adminUserId);
    DECLARE @allowedUserCount AS INT;
    SET @allowedUserCount = (SELECT COUNT(userId)
                             FROM   #tblAllowedUserIds);
    IF (@allowedUserCount = 0)
        BEGIN
            INSERT INTO #tblAllowedUserIds
            SELECT DISTINCT Participant_User_Id
            FROM   Quiz_Participants
                   INNER JOIN
                   #tblQuizIds
                   ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId;
        END
    IF @isUDFFilterToBeApplied = 1
       AND (@udfFilterJson IS NOT NULL
            OR @searchText IS NOT NULL
            OR @searchStringForEncryption IS NOT NULL)
        BEGIN
            CREATE TABLE #tblFilteredUserIds (
                User_Id INT
            );
            IF ISNULL(@columnEncrytpionEnabled, 0) = 1
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIdsForEncryptedDB @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchStringForEncryption, NULL, NULL, NULL;
                END
            ELSE
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIds @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchText, NULL, NULL, NULL;
                END
            SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)';
            SET @totalUserCount = (SELECT COUNT(Participant_User_Id)
                                   FROM   Quiz_Participants
                                          INNER JOIN
                                          #tblQuizIds
                                          ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId
                                          INNER JOIN
                                          #tblFilteredUserIds
                                          ON Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
                                          INNER JOIN
                                          #tblAllowedUserIds
                                          ON Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
                                   WHERE  Participant_Status = 2);
        END
    ELSE
        BEGIN
            SET @totalUserCount = (SELECT COUNT(DISTINCT Participant_User_Id)
                                   FROM   Quiz_Participants
                                          INNER JOIN
                                          #tblQuizIds
                                          ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId
                                          INNER JOIN
                                          #tblAllowedUserIds
                                          ON Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
                                   WHERE  Participant_Status = 2);
        END
    DECLARE @IdentityResultRange AS NVARCHAR (MAX);
    DECLARE @AssessmentResultRange AS NVARCHAR (MAX);
    SET @IdentityResultRange = '';
    SET @AssessmentResultRange = '';
    IF (@identityResultType = 1)
        BEGIN
            SET @IdentityResultRange = ' WHERE qp.Identity_Result_Score >= 0.7 ';
        END
    ELSE
        IF (@identityResultType = 2)
            BEGIN
                SET @IdentityResultRange = ' WHERE qp.Identity_Result_Score >= 0.5 AND qp.Identity_Result_Score < 0.7 ';
            END
        ELSE
            IF (@identityResultType = 3)
                BEGIN
                    SET @IdentityResultRange = ' WHERE qp.Identity_Result_Score < 0.5 ';
                END
    IF (@assessmentResultType = 1)
        BEGIN
            SET @AssessmentResultRange = ' AND (lac.Activity_Score >= 0 AND lac.Activity_Score <= 30) ';
        END
    ELSE
        IF (@assessmentResultType = 2)
            BEGIN
                SET @AssessmentResultRange = ' AND (lac.Activity_Score > 30 AND lac.Activity_Score <= 70) ';
            END
        ELSE
            IF (@assessmentResultType = 3)
                BEGIN
                    SET @AssessmentResultRange = ' AND (lac.Activity_Score > 70 AND lac.Activity_Score <= 100) ';
                END
    IF (@identityResultType != 0
        AND @assessmentResultType != 0)
        BEGIN
            SET @Query = 'insert into #tblFilterQuizUserIds
		select Quiz_ID, Participant_User_Id from Quiz_Participants as qp
		join #tblQuizIds on #tblQuizIds.quizId = qp.Quiz_id
		join Learner_Activity_Completion as lac on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id' + @IdentityResultRange + @AssessmentResultRange;
            EXECUTE (@Query);
        END
		

--'IIF(qp.Timespent is NULL,(qsv.QuestionCount * 120000),qp.Timespent)' add for handling null value in Quiz_Participants timeSpent 

    SET @Query = N'
        insert into #tblUserDetails
        select 
        Users.User_Id,
        User_Status
        from Users
        where Users.User_Id in
        (
        select Participant_User_Id from Quiz_Participants 
        JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
        JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
        )' + @FilterQuery + '
        ' + CASE WHEN @isPaginated = 1 THEN ' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' Users.Updated_On', ' Display_Name') + ' OFFSET ' + CAST (@offSet AS VARCHAR (20)) + ' ROWS 
        FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY
        ' ELSE '' END + '';
            EXECUTE (@Query);
            SET @Query = N'
        select 
        us.user_id as userId,
        tblUsers.Display_Name as fullName,
        tblUsers.First_Name as firstName ,
        tblUsers.Last_Name as lastName ,
        tblUsers.user_name as userName,
        us.User_Status as userStatus,
        tblUsers.Email,
        qp.Updated_On as completionDate,
		IIF(qp.Timespent is NULL,(qsv.QuestionCount * 120000),qp.Timespent) as timeSpent, 
        qp.Identity_Result_Score as identityResultScore,
        qp.Identity_Result as identityResult,
        u.Display_Name as identityFullName,
        qp.Identity_Updated_On as identityUpdatedOn,
        qp.Modified_Result as modifiedResult,
        qsv.CorrectCount as correctQuestionCount,
        qsv.UserScore as score,
        qsv.UserScorePercentage as scorePercentage,
        qsv.QuestionTotalScore as totalScore,
        qsv.Result as quizCompletionStatus,
        '+IIF(@quizQuestionsCount is null ,'qsv.QuestionCount',@quizQuestionsCount)+' as totalQuestionCount,
        JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
		CASE WHEN qsv.AttemptNumber = 0
        THEN
        (
        select top 1 Number from 
        Numbers_View
        left join Quiz_Participants_Past_Attempts on Number = Quiz_Participants_Past_Attempts.Attempt_Number and quiz_id = #tblQuizIds.quizId  and Participant_User_Id = us.user_id 
        where Attempt_Number is null 
        order by Number
        ) ELSE
        qsv.AttemptNumber
        END as attemptCount,
		(select count(1) from Module_Audiences_Archive mau
		join Module_Activities_Mapping mam on mau.Module_ID=Mam.Module_ID
		where User_id=us.user_id and Archival_Type in (1,3)
		and Activity_Id=qsv.ActivityId)
		as resetCount,'
+
CASE WHEN @fetchParticipantAnswers = 1 THEN '(
        select
        Question_No as questionNo,
        is_Correct as isCorrect, 
        JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
        from
        Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
        FOR JSON PATH
        ) as quizAnswerDetails,' ELSE '' END + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'instructorName, batchName,') + @ColumnName + '
        from #tblQuizIds
        INNER JOIN QuizScore_Attempts_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
        INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
        left join 
        (
	        select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,0 as Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants
	        ' + IIF (@identityResultType != 0
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                AND @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants.Participant_User_Id', '') + '
	        UNION
	        select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants_Past_Attempts
	        ' + IIF (@identityResultType != 0
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              AND @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants_Past_Attempts.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants_Past_Attempts.Participant_User_Id', '') + '
        ) as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID and qsv.AttemptNumber = qp.Attempt_Number
        inner join #tblUserDetails as us on qsv.UserId = us.User_Id
        INNER JOIN Users tblUsers ON tblUsers.User_Id = us.User_Id
        --JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
        ' + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'join #tblIltBatchDetails ilt on ilt.UserId = qsv.UserId') + '
        left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
        left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
        where qp.Participant_Status = 2 

        order by ' + IIF (1 = @ColumnEncrytpionEnabled, ' completionDate', ' tblUsers.user_name') + ',attemptCount
        ';
    EXECUTE (@Query);
END

GO
---- End of Script 3


CREATE OR ALTER PROCEDURE [dbo].[GetQuizAnalyticsByUser] @quizIds NVARCHAR(MAX),
                                                         @isPaginated bit = 0,
                                                         @offSet INT = 0,
                                                         @rowCount INT = 0,
                                                         @fetchParticipantAnswers bit,
                                                         @adminUserId int,
                                                         @isUDFFilterToBeApplied bit = 0,
                                                         @udfFilterJson NVARCHAR(MAX) = null,
                                                         @searchText NVARCHAR(MAX) = null,
                                                         @totalUserCount INT = 0 OUTPUT,
                                                         @identityResultType INT = 0,
                                                         @assessmentResultType INT = 0,
							 @searchStringForEncryption NVARCHAR (150)=NULL
AS
BEGIN

    --DROP TABLE IF EXISTS #tblUserDetails
    --DROP TABLE IF EXISTS #tblQuizIds
    --DROP TABLE IF EXISTS #tblAllowedUserIds
    --DROP TABLE IF EXISTS #tblIltBatchDetails

    CREATE TABLE #tblQuizIds (
        quizId INT
    );
    CREATE TABLE #tblIltBatchDetails (
        UserId         INT            ,
        batchName      NVARCHAR (1000),
        instructorName NVARCHAR (MAX) 
    );
    IF (@quizIds IS NOT NULL
        AND LEN(@quizIds) > 0)
        BEGIN
            INSERT INTO #tblQuizIds
            SELECT value
            FROM   string_split (@quizIds, ',');
        END
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @FilterQuery AS NVARCHAR (MAX);
    SET @FilterQuery = '';
    DECLARE @ColumnName AS NVARCHAR (MAX);
    DECLARE @TableColumns AS NVARCHAR (MAX);
    DECLARE @IdentityResultRange AS NVARCHAR (MAX);
    SET @IdentityResultRange = '';
    DECLARE @AssessmentResultRange AS NVARCHAR (MAX);
    SET @AssessmentResultRange = '';
    DECLARE @ColumnEncrytpionEnabled AS BIT;
    DECLARE @allowedDuration INT = NULL;
    DECLARE @quizQuestionsCount AS NVARCHAR (MAX);
	SET @quizQuestionsCount = (SELECT top 1 JSON_VALUE(Quiz_MetaData, '$.questionCount') FROM quizzes q join #tblQuizIds tq 
                            on tq.quizId = q.quiz_Id
                            WHERE Quiz_MetaData <> '' AND ISJSON(ISNULL(Quiz_MetaData,'{}')) = 1)
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
    DECLARE @totalCountQuery AS NVARCHAR (MAX);
    DECLARE @isIltQuizActivity AS INT;

    SET @allowedDuration = (SELECT  top 1 JSON_VALUE(Quiz_Metadata, '$.allowedDuration') * 60 * 1000 FROM quizzes q 
                            join #tblQuizIds tq 
                            on tq.quizId = q.quiz_Id
                            WHERE ISJSON(Quiz_Metadata) = 1 
                            and Quiz_Metadata is not null
                            and JSON_VALUE(Quiz_Metadata, '$.allowedDuration') > 0)

    IF (@identityResultType = 1)
        BEGIN
            SET @IdentityResultRange = ' AND qp.Identity_Result_Score >= 0.7 ';
        END
    ELSE
        IF (@identityResultType = 2)
            BEGIN
                SET @IdentityResultRange = ' AND qp.Identity_Result_Score >= 0.5 AND qp.Identity_Result_Score < 0.7 ';
            END
        ELSE
            IF (@identityResultType = 3)
                BEGIN
                    SET @IdentityResultRange = ' AND qp.Identity_Result_Score < 0.5 ';
                END
    IF (@assessmentResultType = 1)
        BEGIN
            SET @AssessmentResultRange = ' AND (lac.Activity_Score >= 0 AND lac.Activity_Score <= 30) ';
        END
    ELSE
        IF (@assessmentResultType = 2)
            BEGIN
                SET @AssessmentResultRange = ' AND (lac.Activity_Score > 30 AND lac.Activity_Score <= 70) ';
            END
        ELSE
            IF (@assessmentResultType = 3)
                BEGIN
                    SET @AssessmentResultRange = ' AND (lac.Activity_Score > 70 AND lac.Activity_Score <= 100) ';
                END
    IF EXISTS (SELECT Mapping_Type
               FROM   #tblQuizIds AS qid
                      INNER JOIN
                      Module_Activities_Mapping AS mam
                      ON mam.Activity_ID = qid.quizId
                         AND Mapping_Type IN (1, 2, 3))
        BEGIN
            SET @isIltQuizActivity = 1;
            IF @ColumnEncrytpionEnabled = 1
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     NULL AS instructorName
                  FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
					 INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Module_ID = mam.Module_Id
                     INNER JOIN
                     Module_Batches AS mb
                     ON cmu.Batch_Id= mb.Batch_Id
                     AND TRY_CAST(JSON_VALUE(ISNULL(NULLIF(mb.Batch_MetaData,''''),''{}''),''$.isNominationBatch'') AS BIT) = 0
                      LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
					 GROUP BY cmu.User_Id, cmu.Batch_Id, mb.Batch_Name';
            ELSE
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     STRING_AGG(u.Display_Name, '', '') AS instructorName
                  FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
					 INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Module_ID = mam.Module_Id
                     INNER JOIN
                     Module_Batches AS mb
                     ON cmu.Batch_Id= mb.Batch_Id
                     AND TRY_CAST(JSON_VALUE(ISNULL(NULLIF(mb.Batch_MetaData,''''),''{}''),''$.isNominationBatch'') AS BIT) = 0
                      LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
					 GROUP BY cmu.User_Id, cmu.Batch_Id, mb.Batch_Name';
            EXECUTE (@Query);
        END
    SELECT @ColumnName = ISNULL(@ColumnName + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    CREATE TABLE #tblUserDetails (
        User_Id     INT,
        User_Status INT
    );
    CREATE TABLE #tblAllowedUserIds (
        userId INT
    );
    INSERT INTO #tblAllowedUserIds
    SELECT User_Id
    FROM   dbo.GetAllowedUserIdsForAdminAccess(@adminUserId);
    DECLARE @allowedUserCount AS INT = (SELECT COUNT(userId)
                                        FROM   #tblAllowedUserIds);
    IF (@allowedUserCount = 0)
        BEGIN
            INSERT INTO #tblAllowedUserIds
            SELECT DISTINCT Participant_User_Id
            FROM   Quiz_Participants
                   INNER JOIN
                   #tblQuizIds
                   ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId;
        END
    IF (@isUDFFilterToBeApplied = 1
        AND @udfFilterJson IS NOT NULL)
       OR @searchText IS NOT NULL
       OR @searchStringForEncryption IS NOT NULL
        BEGIN
            CREATE TABLE #tblFilteredUserIds (
                User_Id INT
            );
            IF (ISNULL(@ColumnEncrytpionEnabled, 0) = 1)
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIdsForEncryptedDB @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchStringForEncryption, NULL, NULL, NULL;
                END
            ELSE
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIds @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchText, NULL, NULL, NULL;
                END
            SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)';
            SET @totalCountQuery = '(select @totalUserCount = COUNT(DISTINCT Participant_User_Id)
                                   from Quiz_Participants as qp
                                            JOIN #tblQuizIds on qp.Quiz_ID = #tblQuizIds.quizId
                                            JOIN #tblAllowedUserIds
                                                 on qp.Participant_User_Id = #tblAllowedUserIds.userId
                                            JOIN #tblFilteredUserIds
                                                 on qp.Participant_User_Id = #tblFilteredUserIds.User_Id
                                            left join Learner_Activity_Completion as lac
                                                 on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
                                   where Participant_Status = 2' + @IdentityResultRange + @AssessmentResultRange + ' )';
            EXECUTE sp_executesql @totalCountQuery, N'@totalUserCount int output', @totalUserCount OUTPUT;
        END
    ELSE
        BEGIN
            SET @totalCountQuery = '(select @totalUserCount = COUNT(DISTINCT Participant_User_Id)
                                   from Quiz_Participants as qp
                                            JOIN #tblQuizIds on qp.Quiz_ID = #tblQuizIds.quizId
                                            left join Learner_Activity_Completion as lac
                                                 on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
                                   where Participant_Status = 2' + @IdentityResultRange + @AssessmentResultRange + ' )';
            EXECUTE sp_executesql @totalCountQuery, N'@totalUserCount int output', @totalUserCount OUTPUT;
        END
    SET @Query = N'
                insert into #tblUserDetails
                select 
                Users.User_Id,
                User_Status
                from Users
                where Users.User_Id in
                (
                select Participant_User_Id from Quiz_Participants
                JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
                JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
                where Participant_Status = 2
                )' + @FilterQuery 
    EXECUTE (@Query);
--'IIF(qp.Timespent is NULL,(qsv.QuestionCount * 120000),qp.Timespent)' add for handling null value in Quiz_Participants timeSpent 

    SET @Query = N'
                select 
                qsv.ActivityId as quizId,
                us.user_id as userId,
                users.Display_Name as fullName,
                users.First_Name as firstName ,
                users.Last_Name as lastName ,
                users.user_name as userName,
                us.User_Status as userStatus,
                users.Email,
                qp.Updated_On as completionDate,
                '+IIF(@allowedDuration is null, 'ISNULL(qp.Timespent, qsv.QuestionCount * 120000)', 'IIF('+cast(@allowedDuration as varchar(100))  +' < ISNULL(qp.Timespent, qsv.QuestionCount * 120000), '+ cast(@allowedDuration as varchar(100)) +', ISNULL(qp.Timespent, qsv.QuestionCount * 120000))') +' as timeSpent,
                qp.Identity_Result_Score as identityResultScore,
                qp.Identity_Result as identityResult,
                u.Display_Name as identityFullName,
                qp.Identity_Updated_On as identityUpdatedOn,
                qp.Modified_Result as modifiedResult,
                qsv.CorrectCount as correctQuestionCount,
                qsv.UserScore as score,
                qsv.UserScorePercentage as scorePercentage,
                qsv.QuestionTotalScore as totalScore,
                qsv.Result as quizCompletionStatus,
                '+IIF(@quizQuestionsCount is null ,'qsv.QuestionCount',@quizQuestionsCount)+' as totalQuestionCount,
                JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
                (
                select count(1)+1 from Quiz_Participants_Past_Attempts
                JOIN #tblQuizIds on Quiz_Participants_Past_Attempts.Quiz_ID = #tblQuizIds.quizId
                JOIN #tblAllowedUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblAllowedUserIds.userId
                where Participant_User_Id = us.user_id
                ) as attemptCount,
				(select count(1) from Module_Audiences_Archive mau
				join Module_Activities_Mapping mam on mau.Module_ID=Mam.Module_ID
				where User_id=us.user_id and Archival_Type in (1,3)
				and Activity_Id=qsv.ActivityId)
				as resetCount,'
		   + CASE WHEN @fetchParticipantAnswers = 1 THEN '(
                        select
                        Question_No as questionNo,
                        is_Correct as isCorrect, 
                        JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
                        from
                        Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
                        FOR JSON PATH
                        ) as quizAnswerDetails,' ELSE '' END + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'instructorName, batchName,') + @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
inner join Users as users on users.User_Id = us.User_Id
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
' + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'join #tblIltBatchDetails ilt on ilt.UserId = qsv.UserId') + '
left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
left join Learner_Activity_Completion as lac on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
where qp.Participant_Status = 2 ' + @IdentityResultRange + @AssessmentResultRange + +' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' qp.Quiz_ID', ' users.Display_Name')
 + CASE WHEN @isPaginated = 1 THEN  ' OFFSET ' + CAST (@offSet AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY ' ELSE '' END + ''; 
EXECUTE (@Query);
END
GO
---- End of Script 4


delete from Entity_Context_Tag_Mapping where Context_Type = 3
GO
---- End of Script 5
