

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
                     Module_Batches AS mb
                     ON mb.Module_Id = mam.Module_ID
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
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name';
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
                     ON mb.Module_Id = mam.Module_ID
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
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name';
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
                qsv.Result as status,
                qsv.QuestionCount as totalQuestionCount,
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
---- End of Script 1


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
                     ON mb.Module_Id = mam.Module_ID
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
                     ON mb.Module_Id = mam.Module_ID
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
        qp.Timespent as timeSpent,
        qp.Identity_Result_Score as identityResultScore,
        qp.Identity_Result as identityResult,
        u.Display_Name as identityFullName,
        qp.Identity_Updated_On as identityUpdatedOn,
        qp.Modified_Result as modifiedResult,
        qsv.CorrectCount as correctQuestionCount,
        qsv.UserScore as score,
        qsv.UserScorePercentage as scorePercentage,
        qsv.QuestionTotalScore as totalScore,
        qsv.Result as status,
        qsv.QuestionCount as totalQuestionCount,
        JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
		CASE WHEN qsv.AttemptNumber = 0
        THEN
        (
        select top 1 Number from 
        Numbers_View
        left join Quiz_Participants_Past_Attempts on Number = Quiz_Participants_Past_Attempts.Attempt_Number and quiz_id = #tblQuizIds.quizId  and Participant_User_Id = us.user_id 
        where Attempt_Number is null 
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
---- End of Script 2


CREATE OR ALTER FUNCTION [dbo].[GetCumulativeTimeSpentForClassroom](@Module_Id int,@Batch_Id int,@User_Id int,@timeZone varchar(50),@fullDayHours DECIMAL,@startTime DATETIME,@endTime DATETIME)
RETURNS INT
AS BEGIN
	DECLARE @timeSpent INT=0;
	DECLARE @sessionCount INT=0;
	DECLARE @daysDiff INT=0;
	
	SELECT @sessionCount=COUNT(*) FROM Batch_Sessions WHERE Batch_id=@Batch_Id and Module_Id=@Module_Id;
	SELECT 
	@daysDiff = (DATEDIFF(DAY,CAST(SWITCHOFFSET(Batch_Start_Date,datepart(tz,Batch_Start_Date  AT TIME ZONE @timeZone)) as DATETIME),CAST(SWITCHOFFSET(Batch_End_Date,datepart(tz,Batch_End_Date  AT TIME ZONE @timeZone)) as DATETIME))) 
	FROM  
	Module_Batches 
	where Module_Id =  @Module_Id and Batch_Id = @Batch_Id
	and
	(
		(@startTime is null or @endTime is null)
		or
		(Batch_Start_Date >= @startTime and Batch_Start_Date <= @endTime)
	);
	
	IF(@sessionCount>0)
	BEGIN
		DECLARE @participationLog NVARCHAR(MAX);
		DECLARE @sessionAttendance table(sessionId int,attendance int);

		SELECT @participationLog=Participation_Log 
		FROM Module_Audiences as ma inner join Modules as m 
		on m.Module_ID=ma.Module_ID 
		where User_ID=@User_Id AND ma.Is_Complete=1 AND m.Module_Type=4 AND m.Module_ID = @Module_Id;

		INSERT INTO @sessionAttendance(sessionId,attendance)
		select sessionId,attendance from openjson(@participationLog,'$.sessionParticipationLog')
		WITH (attendance int,sessionId int)
		WHERE attendance=0;

		SELECT @timeSpent=COALESCE(SUM(DATEDIFF(MINUTE,Session_Start_Date,Session_End_Date)),0) FROM Batch_Sessions as bs
		INNER JOIN @sessionAttendance as sa on bs.Module_SessionRecord_Id=sa.sessionId
		WHERE Module_Id=@Module_Id and Batch_Id=@Batch_Id
		and 
		(
			(@startTime is null or @endTime is null)
			or
			(Session_Start_Date >= @startTime and Session_Start_Date <= @endTime)
		)
		GROUP BY Module_Id,Batch_Id;
	END
	ELSE
		BEGIN
			IF(@daysDiff=0)
				BEGIN
					SELECT @timeSpent=COALESCE(DATEDIFF(MINUTE,Batch_Start_Date,Batch_End_Date),0) FROM Module_Batches
					WHERE Module_Id=@Module_Id and Batch_Id=@Batch_Id
					and
					(
						(@startTime is null or @endTime is null)
						or
						(Batch_Start_Date >= @startTime and Batch_Start_Date <= @endTime)
					)
				END
			ELSE
				BEGIN
					SET @timeSpent=(@daysDiff + 1) * @fullDayHours * 60;
				END
		END
	RETURN @timeSpent;
END

GO
---- End of Script 3


/****** Object:  StoredProcedure [dbo].[InsertActivityUsageRecordsForModuleUser]    Script Date: 6/9/2020 12:09:21 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[MarkModuleCompletionForUser]
  @ModuleId INT,
  @UserId INT,
  @completionDate DateTime = NULL
AS
BEGIN
  DECLARE @ActivityId INT;
  DECLARE @ActivityCount INT = 0;
  DECLARE @CompletedOn DATETIME = ISNULL(@completionDate,GETUTCDATE());
  DECLARE @totalEstimatedDurationForActivities INT = 0;
  DECLARE @DocumentActivityType INT = 1;
  DECLARE @VideoActivityType INT = 8;

  DECLARE db_cursor CURSOR FOR
  SELECT Activity_ID
    FROM Module_Activities_Mapping
    WHERE Module_ID = @ModuleId;

  OPEN db_cursor
  FETCH NEXT FROM db_cursor INTO @ActivityId

  WHILE @@FETCH_STATUS = 0
  BEGIN

    DECLARE @AccessedOn DATETIME;
    DECLARE @StartTime DATETIME;
    DECLARE @estimatedDuration INT;
    DECLARE @activityType INT;
    DECLARE @volume INT;
    DECLARE @metaData NVARCHAR(MAX)= '';

    SELECT @estimatedDuration = Estimated_Duration,
        @activityType = Activity_Type_ID,
        @volume = Activity_Volume
      FROM Activities 
      WHERE Activity_ID = @ActivityId;

    SET @totalEstimatedDurationForActivities = @totalEstimatedDurationForActivities + @estimatedDuration;
    SET @AccessedOn = ISNULL(@completionDate,GETUTCDATE());
    SET @StartTime = DATEADD(SECOND, -@estimatedDuration, @AccessedOn);

    IF(@activityType = @DocumentActivityType)
    BEGIN

      DECLARE @sourceTable TABLE ( duration int );
      DECLARE @pageNo int = 1;
      DECLARE @durationPerPage int = ( @estimatedDuration * 1000 ) / @volume;

      WHILE(@pageNo <= @volume)
      BEGIN
        INSERT INTO @sourceTable VALUES(@durationPerPage);
        SET @pageNo = @pageNo + 1;
      END

      SELECT @metaData = N'[' + STRING_AGG(CAST(duration AS NVARCHAR(MAX)), ',') + ']' 
        FROM @sourceTable;

      DELETE FROM @sourceTable;
    END
    ELSE IF(@activityType = @VideoActivityType)
    BEGIN
      SET @metaData = N'[{"start":0,"end":'+(CAST(@estimatedDuration * 1000 AS NVARCHAR(MAX)))+'}]';
    END

    -- Insert into Learner_Activity_Analytics
    INSERT INTO [dbo].[Learner_Activity_Analytics]
      ([User_Id],
       [Activity_Id],
       [Start_Time],
       [End_Time],
       [Meta_Data],
       [Updated_On],
       [Is_Accessed_Online])
    VALUES
      (@UserId,
       @ActivityId,
       @StartTime,
       @AccessedOn,
       @metaData,
       @AccessedOn,
       1);

    -- Insert into Learner_Activity_Completion
    INSERT INTO [dbo].[Learner_Activity_Completion]
      ([Activity_Id],
       [User_Id],
       [Completion_Metadata],
       [Is_Complete],
       [Completed_On],
       [Cumulative_Time_Spent],
       [Updated_On])
    VALUES
      (@ActivityId,
       @UserId,
       '',
       1,
       @CompletedOn,
       0,
       GETUTCDATE());

    FETCH NEXT FROM db_cursor INTO @ActivityId
  END

  CLOSE db_cursor
  DEALLOCATE db_cursor

  UPDATE Module_Audiences 
    SET Is_Complete = 1,
      Updated_On = GETUTCDATE(),
      Completed_On = @CompletedOn,
      Completion_Percentage = 100,
      Cumulative_Time_Spent = (@totalEstimatedDurationForActivities / 60), 
      Audience_Metadata = JSON_MODIFY(ISNULL(Audience_Metadata, '{}'), '$.isTrainerCompletion',CAST(1 AS BIT))
    WHERE Module_Id = @ModuleId 
      AND User_Id = @UserId

  END

GO
---- End of Script 4


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[RecomputeSelfPacedModuleProgressWithCompletion]
 @ModuleId INT,
 @UserId INT = NULL
AS  
BEGIN

	/**
	this procedure recomputes:
	- Learner_Module_Summary table - Completed_Activities count
	- Module_Audiences table - Percentage_Completion column using activity counts - completed / total
	- Module_Audiences table - Is_Complete column using mandatory activity counts - mandatory-completed / mandatory-total
	- Module_Audiences table - Cumulative_Time_Spent column using individual activity-level times spent
	- Module_Audiences table - Completed_on column using the info on recent activity completion date
	For all users in a module
	*/
	
  DECLARE @Module_Type INT;
  SELECT  @Module_Type = Module_Type FROM Modules WHERE Module_ID = @ModuleId;

  IF(@Module_Type = 4)
  BEGIN
		UPDATE Module_Audiences SET Last_Accessed_On = GETUTCDATE() 
		WHERE Module_ID = @ModuleId AND User_Id = @UserId;
		RETURN;
  END

  DECLARE @tblModuleActivityIds TABLE(Activity_Id INT, Is_Mandatory BIT,groupId varchar(100));
  INSERT INTO @tblModuleActivityIds
  SELECT      MAP.Activity_ID, ACT.Is_Mandatory,JSON_VALUE(Mapping_Meta_Data,'$.groupId') as groupId
  FROM        Module_Activities_Mapping MAP
  INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
  WHERE       MAP.Module_ID = @ModuleId;

  DECLARE @TotalActivitiesCount INT 
  SET @TotalActivitiesCount = 0;
  SELECT @TotalActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds

  DECLARE @MandatoryActivitiesCount INT;
  SELECT  @MandatoryActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds WHERE Is_Mandatory = 1 


  IF(@TotalActivitiesCount > 0)
  BEGIN
	  
	-- Prepare this data set for user completion on activities in the module 
	-- for updating analytics tables
	DECLARE @UserActivitiesCompletionMetrics TABLE (
		User_ID INT,
		Accessed_Activities_Count INT,
		Activities_Total_Time_Spent_Mins INT,
		Recent_Activity_Completed_On DATETIME NULL,
		Completed_Activities_Count INT,
		Completed_Mandatory_Activities_Count INT,
		Started_On DATETIME,
		Last_Accessed_On DATETIME
	)
	INSERT INTO @UserActivitiesCompletionMetrics
	SELECT DISTINCT MA.User_ID,
		   ISNULL(ACT_ACCESS_DATA.Accessed_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_DATA.Activities_Total_Time_Spent_Mins, 0),
		   ACT_COMP_DATA.Recent_Activity_Completed_On,
		   ISNULL(ACT_COMP_DATA.Completed_Activities_Count, 0),
		   ISNULL(ACT_COMP_MANDANT_DATA.Completed_Mandatory_Activities_Count, 0),
		   ACT_ACCESS_DATA.Started_On,
		   ACT_ACCESS_DATA.Last_Accessed_On
	FROM   Module_Audiences MA
	LEFT OUTER JOIN (
	  	  SELECT      COMP.User_Id, 
	              	  MAX(COMP.Completed_On) AS Recent_Activity_Completed_On,
				  	  COUNT(DISTINCT IDS.groupId) AS Completed_Activities_Count
	  	  FROM        Learner_Activity_Completion COMP
	  	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	  	  WHERE       COMP.Is_Complete = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	  	  GROUP BY    COMP.User_Id
	) ACT_COMP_DATA ON MA.User_Id = ACT_COMP_DATA.User_id
	LEFT OUTER JOIN (
	  	  SELECT      COMP.User_Id, 
				  	  COUNT(Distinct IDS.groupId) AS Completed_Mandatory_Activities_Count				  	  
	  	  FROM        Learner_Activity_Completion COMP
	  	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	  	  WHERE       COMP.Is_Complete = 1 AND IDS.Is_Mandatory = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	  	  GROUP BY    COMP.User_Id
	) ACT_COMP_MANDANT_DATA ON MA.User_Id = ACT_COMP_MANDANT_DATA.User_id
	LEFT OUTER JOIN (
	  	  SELECT      ANALS.User_Id, 
				  	  COUNT (DISTINCT IDS.groupId) AS Accessed_Activities_Count,
					  CASE WHEN (SUM(DATEDIFF(MINUTE, Start_Time, End_Time)) = 0)
					  THEN 1 ELSE SUM(DATEDIFF(MINUTE, Start_Time, End_Time)) END AS Activities_Total_Time_Spent_Mins,
					  MIN(Start_Time) as Started_On,
					  MAX(Start_Time) as Last_Accessed_On
	  	  FROM        Learner_Activity_Analytics ANALS
	  	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = ANALS.Activity_Id
	      WHERE       (@UserId IS NULL OR ANALS.User_Id = @UserId)
	  	  GROUP BY    ANALS.User_Id
	) ACT_ACCESS_DATA ON MA.User_Id = ACT_ACCESS_DATA.User_Id 
	WHERE  MA.Module_ID = @ModuleId
	AND    (@UserId IS NULL OR MA.User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary
	SET    Learner_Module_Summary.Completed_Activities = ACT.Completed_Activities_Count,
           Updated_On = GETUTCDATE()
	FROM   Learner_Module_Summary
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Learner_Module_Summary.User_Id
	WHERE Learner_Module_Summary.Module_Id = @ModuleId
	AND   (@UserId IS NULL OR Learner_Module_Summary.User_Id = @UserId);

	-- Update all MOdule_Audience Records
	-- Use @UserActivitiesCompletionMetrics to update Module_Audiences records
	UPDATE Module_Audiences
	SET    Module_Audiences.Completion_Percentage = (
				CASE 
					WHEN (ACT.Completed_Activities_Count > 0 AND @MandatoryActivitiesCount > 0) THEN 
						CASE WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count
						THEN
							100
						ELSE
							100 * (CAST (ACT.Completed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)
						END
					WHEN ACT.Completed_Activities_Count > 0 
						THEN
							100 * (CAST (ACT.Completed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)					
					WHEN ACT.Accessed_Activities_Count > 0 
						THEN -- Each accessed activity gets 50% completion
							50 * (CAST (ACT.Accessed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)
					ELSE 0
				END
	  	   ),
       	   Module_Audiences.Is_Complete = (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count THEN 1 ELSE 0
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN 1 ELSE 0
						END
				END
	  	   ),
		   Module_Audiences.Cumulative_Time_Spent = ACT.Activities_Total_Time_Spent_Mins,
		   Module_Audiences.Started_On = ACT.Started_On,
		   Module_Audiences.Last_Accessed_On =  ACT.Last_Accessed_On,
		   Module_Audiences.Completed_On = 
		   (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
				END
	  	   ),
		  Module_Audiences.Audience_Metadata = (  
		  		CASE 
					WHEN (@MandatoryActivitiesCount > 0 AND @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count) 
							OR @TotalActivitiesCount <= ACT.Completed_Activities_Count
					THEN 
						CASE 
							WHEN Audience_Metadata IS NOT NULL AND CAST(JSON_VALUE(Audience_metadata, '$.isTrainerCompletion') AS BIT) = 1
								THEN Audience_Metadata
							ELSE 
								JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)) 
						END
					ELSE 
						CASE 
							WHEN (@MandatoryActivitiesCount > ACT.Completed_Mandatory_Activities_Count 
									OR @TotalActivitiesCount > ACT.Completed_Activities_Count) 
								THEN 
									JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)) 
							ELSE
								Audience_Metadata
						END
				END
		  ),
		  Module_Audiences.Average_Score = tbl.Score,
		  Module_Audiences.Pass_Percentage = tbl.PassPercentage,
	  	  Updated_On = GETUTCDATE()
	FROM   Module_Audiences
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Module_Audiences.User_Id
	LEFT JOIN 
	        (
		        SELECT
		        @ModuleId as moduleId,
		        lac.User_Id as userId,
		        AVG(Activity_Score) as Score,
		        CASE WHEN COUNT(Activity_Result) > 0 
			        THEN CAST(COUNT(case when Activity_Result = 'Pass' then 1 else null end) / CAST(COUNT(Activity_Result) as decimal(18,2)) * 100 as INT)
			        ELSE 0
		        END as PassPercentage 
		        FROM Learner_Activity_Completion lac
		        JOIN Module_Activities_Mapping mam on lac.Activity_Id = mam.Activity_ID
		        WHERE mam.Module_ID = @ModuleId
		        GROUP BY lac.User_Id,mam.Module_ID
	        ) as tbl on tbl.moduleId = Module_Audiences.Module_ID AND Module_Audiences.User_Id = tbl.userId
	WHERE  Module_Audiences.Module_Id = @ModuleId
	AND    (@UserId IS NULL OR Module_Audiences.User_Id = @UserId);

  END

  ELSE
  BEGIN

	-- Update all MOdule_Audience Records
	UPDATE Module_Audiences
	SET    Completion_Percentage = 0,
		   Is_Complete = 0,
		   Started_On = null,
		   Last_Accessed_On = null,
		   Completed_On = NULL,
		   Cumulative_Time_Spent = 0,
		   Updated_On = GETUTCDATE(),
		   Audience_Metadata = JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)),
		   Average_Score = NULL,
		   Pass_Percentage = NULL
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary 
	SET    Completed_Activities = 0
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

  END  

END  

GO
---- End of Script 5


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[SelfPacedAudienceBulkReset]
	-- Add the parameters for the stored procedure here
	@userIdsJson NVARCHAR(MAX),
	@moduleId INT,
	@isAutoReset BIT = 0,
	@isUnenrollment BIT = 0,
	@resetType INT = 1
AS
BEGIN
	DECLARE @now datetime = GETUTCDATE();
	DECLARE @error nvarchar(max) = NULL;
	DECLARE @resetDelayInDays int;
	DECLARE @moduleType int;
	
	SET @resetDelayInDays = (SELECT JSON_VALUE(Module_Metadata, '$.resetDelayInDays') FROM Modules WHERE Module_Id = @moduleId);
	SET @moduleType = (SELECT Module_Type FROM Modules WHERE Module_ID = @moduleId)
	
	CREATE TABLE #tblInputUserIds
	(
	  User_Id INT
	);

	CREATE TABLE #tblModuleActivities
	(
		Activity_Id int,
		Activity_Type_Id int
	);

	CREATE TABLE #blobAssetsToDelete
	(
		Blob_Url nvarchar(1000)
	);

	CREATE TABLE #assignmentIdsToRemoveNotifications
	(
		Assignment_Id int
	);

	CREATE TABLE #surveyResponseTokens
	(
		Token nvarchar(500)
	);

	IF EXISTS(SELECT 1 FROM Modules WHERE Module_ID = @moduleId)
	BEGIN TRY
 
      BEGIN TRANSACTION

			-- users to reset module who exists in module_audience table
			INSERT INTO #tblInputUserIds 
			SELECT DISTINCT value 
			FROM OPENJSON(@userIdsJson,'$')
			INNER JOIN Module_Audiences
				on Module_Audiences.User_Id = value
			WHERE Module_Audiences.Module_ID = @moduleId;

			--Activities of the module
			INSERT INTO #tblModuleActivities
				 ( Activity_Id, Activity_Type_Id )
			SELECT distinct Activities.Activity_Id, Activities.Activity_Type_ID FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID 
			WHERE Module_ID = @moduleId;

			INSERT INTO #assignmentIdsToRemoveNotifications
				( Assignment_Id )
			SELECT distinct #tblModuleActivities.Activity_Id
			FROM #tblModuleActivities
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--Archive Module_Audiences record
			IF @isAutoReset = 1 OR @resetType = 3
			BEGIN
				INSERT INTO Module_Audiences_Archive
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On, Started_On, Last_Accessed_On, Average_Score,Archival_Type )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now, Started_On, Last_Accessed_On, Average_Score, @resetType 
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			END


			--removing module usage entries for users
			--tables to remove records
	
			--1. Participant_Activity_Engagement_Analytics
			INSERT INTO Participant_Activity_Engagement_Analytics_DELETED
				 ( Participant_Id, Participant_Session_Id, Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, Updated_On )
			SELECT Participant_Id, Participant_Session_Id, Participant_Activity_Engagement_Analytics.Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, @now
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Participant_Activity_Engagement_Analytics.Participant_Id = #tblInputUserIds.User_Id

			DELETE Participant_Activity_Engagement_Analytics
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Participant_Activity_Engagement_Analytics.Participant_Id = #tblInputUserIds.User_Id

			--2. Learner_Activity_Completion
			INSERT INTO Learner_Activity_Completion_DELETED
				 ( Activity_Id, User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent, Updated_On )
			SELECT Learner_Activity_Completion.Activity_Id, Learner_Activity_Completion.User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent,  @now
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Completion.User_Id = #tblInputUserIds.User_Id

			DELETE Learner_Activity_Completion
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Completion.User_Id = #tblInputUserIds.User_Id

			--3. Learner_Activity_Analytics
			INSERT INTO Learner_Activity_Analytics_DELETED
				 ( Analytics_Id, User_Id, Activity_Id, Start_Time, End_Time, Meta_Data, Updated_On )
			SELECT Analytics_Id, Learner_Activity_Analytics.User_Id, Learner_Activity_Analytics.Activity_Id, Start_Time, End_Time, Meta_Data,  @now	
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Analytics.User_Id = #tblInputUserIds.User_Id

			DELETE Learner_Activity_Analytics
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Analytics.User_Id = #tblInputUserIds.User_Id

			--4. Learner_Module_Summary
			INSERT INTO Learner_Module_Summary_DELETED
				 ( Module_Id, User_Id, Completed_Activities, Updated_On )
			SELECT Module_Id, Learner_Module_Summary.User_Id, Completed_Activities, @now
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputUserIds on Learner_Module_Summary.User_Id = #tblInputUserIds.User_Id
			WHERE Learner_Module_Summary.Module_Id = @moduleId

			DELETE Learner_Module_Summary
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputUserIds on Learner_Module_Summary.User_Id = #tblInputUserIds.User_Id
			WHERE Learner_Module_Summary.Module_Id = @moduleId

			--5. Quiz_Participants
			INSERT INTO Quiz_Participants_DELETED
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent, Meta_Data )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent, Meta_Data
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--6 Quiz_Participant_Answers
			INSERT INTO Quiz_Participant_Answers_DELETED
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, @now, Participant_Answer_Data
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--7. Quiz_Participants_Past_Attempts 
			INSERT INTO Quiz_Participants_Past_Attempts_DELETED
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent, Attempt_Number )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent, Attempt_Number
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants_Past_Attempts
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ
	
			--8. Quiz_Participant_Answers_Past_Attempts
			INSERT INTO Quiz_Participant_Answers_Past_Attempts_DELETED
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On, Attempt_Number, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, @now, Attempt_Number, Participant_Answer_Data
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers_Past_Attempts
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--9. Question_User_Responses --FLAHSCARD
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds 
				on Question_User_Responses.User_Id = #tblInputUserIds.User_Id
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds 
				on Question_User_Responses.User_Id = #tblInputUserIds.User_Id
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD

			--10. File_Attachment_Pages - ASSIGNMENT
			INSERT INTO #blobAssetsToDelete
				 ( Blob_Url )
			SELECT File_Attachment_Pages.Page_Url 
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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			INSERT INTO File_Attachment_Pages_DELETED 
				 ( Attachment_Id, Page_Sequence, Page_Url, Page_Size, Updated_On )
			SELECT File_Attachment_Pages.Attachment_Id, Page_Sequence, Page_Url, Page_Size, @now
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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			--11. File_Attachments
			INSERT INTO #blobAssetsToDelete
				 ( Blob_Url )
			SELECT File_Attachments.Orginal_File_Url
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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			INSERT INTO File_Attachments_DELETED 
				 ( Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable, Updated_On, Uploaded_By, Uploaded_For )
			SELECT Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable, @now, Uploaded_By, Uploaded_For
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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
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
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			--12. Question_User_Responses - ASSIGNMENT
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--13. Assignment_Participants
			INSERT INTO Assignment_Participants_DELETED
				 ( Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On )
			SELECT Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On
			FROM Assignment_Participants
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Assignment_Participants.Participant_User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Assignment_Participants
			FROM Assignment_Participants
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Assignment_Participants.Participant_User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--14. Question_User_Responses - INTERACTIVE_VIDEO
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO

			DELETE Question_User_Responses
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO
			
			--15. User_Preference			
			INSERT INTO User_Preference
				 ( User_Id, User_Preference, Updated_On )
			SELECT #tblInputUserIds.User_Id, CAST('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' + CAST(IsNull(Module_Audiences.Cumulative_Time_Spent, 0) as nvarchar(100)) + ' }' as nvarchar(max)), @now
			FROM #tblInputUserIds
			INNER JOIN Module_Audiences 
				on Module_Audiences.User_Id = #tblInputUserIds.User_Id
				and Module_Audiences.Module_ID = @moduleId
			LEFT JOIN User_Preference 
				on #tblInputUserIds.User_Id = User_Preference.User_Id
			WHERE User_Preference.User_Id is null


			UPDATE User_Preference
				SET User_Preference.User_Preference = IIF(
					ISNULL(ISJSON(User_Preference.User_Preference), 0) = 0,
					CAST('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' + IsNull(Module_Audiences.Cumulative_Time_Spent, 0) + ' }' as nvarchar(max)),
					CAST(JSON_MODIFY(User_Preference.User_Preference, '$.unEnrolledModulesCumulativeTimeSpent', CAST(ISNULL(JSON_VALUE(User_Preference.User_Preference, '$.unEnrolledModulesCumulativeTimeSpent'), 0) AS int) + IsNull(Module_Audiences.Cumulative_Time_Spent, 0)) as nvarchar(max))
				)
			FROM User_Preference
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = User_Preference.User_Id
			INNER JOIN Module_Audiences
				on Module_Audiences.User_Id = #tblInputUserIds.User_Id
				and Module_Audiences.Module_ID = @moduleId


			--16. User_Certificates
			INSERT INTO User_Certificates_DELETED
				 ( User_Certificate_Id, User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, Updated_On, MetaData, Certificate_PDF_Url )
			SELECT User_Certificate_Id, User_Certificates.User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, @now, MetaData, Certificate_PDF_Url
			FROM User_Certificates
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = User_Certificates.User_Id
			WHERE User_Certificates.Certificate_Entity_Id = @moduleId
			AND User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE

			DELETE User_Certificates
			FROM User_Certificates
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = User_Certificates.User_Id
			WHERE User_Certificates.Certificate_Entity_Id = @moduleId
			AND User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE

			--17. Mark Quizzes draft if there are no submissions post delete
			UPDATE Quizzes
			SET Quizzes.Quiz_Status = 1, -- DRAFT
				Quizzes.Is_Published = 0
			FROM Quizzes
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Quizzes.Quiz_ID
				and #tblModuleActivities.Activity_Type_Id = 3 -- Activity Id 3 is for QUIZ
			WHERE (
				SELECT COUNT(1) 
				FROM Quiz_Participants
				WHERE Quiz_Participants.Quiz_ID = Quizzes.Quiz_ID
				AND Quiz_Participants.Participant_Status = 2 -- Participant_Status 2 is for SUBMITTED
			) = 0

			--18. Mark Assignment draft if there are no submissions post delete
			UPDATE Assignments
			SET Assignments.Assignment_Status = 1 -- DRAFT
			FROM Assignments
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignments.Assignment_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Id 2 is for ASSIGNMENT
			WHERE (
				SELECT COUNT(1) 
				FROM Assignment_Participants
				WHERE Assignment_Participants.Assignment_Id = Assignments.Assignment_Id
				AND Assignment_Participants.Participant_Status IN (2,4,7) -- Participant_Status 2,4,7 is for SUBMITTED, SUBMITTED_AND_GRADED AND SUBMITTED_AND_GRADED_BY_MANAGER
			) = 0


			--capture response tokens
			INSERT INTO #surveyResponseTokens
			SELECT distinct JSON_VALUE(JSON_VALUE(Audience_Metadata, '$.webhookResponse'), '$.form_response.token')
			FROM Module_Audiences
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Module_Audiences.User_Id
			WHERE Module_Audiences.Module_ID = @moduleId
			AND ISJSON(Audience_Metadata) = 1 
			AND JSON_VALUE(Audience_Metadata, '$.webhookResponse') is not null
			AND ISJSON(JSON_VALUE(Audience_Metadata, '$.webhookResponse')) = 1
			AND JSON_QUERY(JSON_VALUE(Audience_Metadata, '$.webhookResponse'), '$.form_response') is not null

			IF @isUnenrollment <> 1
			BEGIN
			--Update the module_audience table with changed due date
				UPDATE Module_Audiences
				SET Module_Audiences.Is_Complete = 0,
					Module_Audiences.Completed_On = null,
					Module_Audiences.Started_On = null,
					Module_Audiences.Completion_Percentage = 0,
					Module_Audiences.Updated_On = @now,
					Module_Audiences.Cumulative_Time_Spent = 0,
					Module_Audiences.Pass_Percentage = NULL,
					Module_Audiences.Average_Score = NULL,
					Module_Audiences.Completion_Due_Date = IIF(@isAutoReset = 1 and @resetDelayInDays is not null, DATEADD(DAY, @resetDelayInDays, @now), Module_Audiences.Completion_Due_Date),
					Audience_Metadata = (
						CASE WHEN @moduleType = 1 
							THEN JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT))
						ELSE IIF(ISJSON(Audience_Metadata) = 1 and JSON_VALUE(Audience_Metadata, '$.webhookResponse') is not null, JSON_MODIFY(Audience_Metadata, '$.webhookResponse', ''), NULL)
						END
					)
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			END

			IF @isUnenrollment = 1
			BEGIN

				INSERT INTO Module_Audiences_DELETED
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Started_On, Last_Accessed_On, Average_Score )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Started_On, Last_Accessed_On, Average_Score
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			
				DELETE ma from Module_Audiences ma
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = ma.User_Id
				WHERE ma.Module_Id = @moduleId

				DELETE maa from Module_Audiences_Archive maa
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = maa.User_Id
				WHERE maa.Module_Id = @moduleId
			END

		IF @@TRANCOUNT > 0
         COMMIT
		
   END TRY

   BEGIN CATCH 

      IF @@TRANCOUNT > 0
         ROLLBACK
	 SELECT @error = ERROR_MESSAGE()

   END CATCH
   SELECT @error
	SELECT distinct Assignment_Id FROM #assignmentIdsToRemoveNotifications
	SELECT distinct Blob_Url FROM #blobAssetsToDelete
	SELECT distinct Token FROM #surveyResponseTokens
END
GO
---- End of Script 6


CREATE OR ALTER  PROCEDURE [dbo].[InsertToDeletedTable]
	 @tableName NVARCHAR(200),
	 @whereCondition NVARCHAR(MAX)
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION
		DECLARE @moduleSurvey NVARCHAR(10) = '1'
		DECLARE @standAloneSurvey NVARCHAR(10) = '3'
		DECLARE @columns NVARCHAR(MAX)
		DECLARE @query NVARCHAR(MAX)

		SET @columns = STUFF((SELECT  ',' + CONCAT(@tableName,'.',Name)
							FROM syscolumns
							WHERE Id = OBJECT_ID(@tableName) AND Name != 'Global_Row_Id' AND Name != 'Updated_On' and iscomputed <> 1
						FOR XML PATH('')), 1, 1, '')
		
		IF NOT @tableName like 'Evaluation%'
		BEGIN
			--For archived table we are not managing separate deleted table
			IF @tableName = 'User_Sessions_Archived'
			BEGIN
				SET @query = 'INSERT INTO User_Sessions_Deleted (' + @columns + ',Updated_On) SELECT ' + @columns + ',GETUTCDATE() FROM ' + @tableName + ' ' + @whereCondition + ';'
			END
			ELSE
			BEGIN
				SET @query = 'INSERT INTO ' + @tableName + '_Deleted (' + @columns + ',Updated_On) SELECT ' + @columns + ',GETUTCDATE() FROM ' + @tableName + ' ' + @whereCondition + ';'
			END
		END
		ELSE
		BEGIN
			-- For Evaluation we have to insert in delete tables based on Evaluation type
			SET @query = 'INSERT INTO ' + @tableName + '_Deleted (' + @columns + ',Updated_On) SELECT ' + @columns + ',GETUTCDATE() 
			FROM ' + @tableName + 
			' inner join Evaluations on ' + @tableName + '.Evaluation_Id = Evaluations.Evaluation_Id ' 
			+ @whereCondition + ' and Evaluation_Type in (' + @moduleSurvey + ',' + @standAloneSurvey + ')'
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
---- End of Script 7


CREATE OR ALTER TRIGGER TrgAfterDelete_Evaluation_Responses ON Evaluation_Responses
FOR DELETE
AS  

DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluatorUserId INT;
DECLARE @evaluationQuestionId INT;
DECLARE @externalQuestionId NVARCHAR(100);
DECLARE @points INT;
DECLARE @yesOrNo INT;
DECLARE @choice NVARCHAR(MAX);

DECLARE evaluation_responses_delete_trg_cursor CURSOR LOCAL FOR 
SELECT 
	DELETED.Evaluation_Id, DELETED.Evaluation_Run_Id, DELETED.Evaluator_User_Id, 
	DELETED.Evaluation_Question_Id, DELETED.External_Question_Id, DELETED.Points,
	DELETED.Yes_Or_No, DELETED.Choice 
FROM DELETED
JOIN Evaluations E ON E.Evaluation_Id = DELETED.Evaluation_Id
WHERE
	-- restricting OJT checkpoints here to support partial save
	E.Evaluation_Type not in (3,5) OR (E.Evaluation_Type = 3 AND (SELECT TOP 1 Evaluation_Status FROM Evaluation_Audiences WHERE Evaluation_Id = DELETED.Evaluation_Id AND Evaluator_User_Id = DELETED.Evaluator_User_Id AND Evaluation_Run_Id = DELETED.Evaluation_Run_Id) = 1)

OPEN evaluation_responses_delete_trg_cursor  
FETCH NEXT FROM evaluation_responses_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice

WHILE @@FETCH_STATUS = 0  
BEGIN
	DECLARE @count INT
	DECLARE @sum DECIMAL
	DECLARE @questionType INT = null

	select @questionType = Evaluation_Question_Type  from Evaluation_Questions 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)


	-- Update Count Aggregate
	UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) - 1,Aggregation_Value = ISNULL(Aggregation_Value,0) - 1 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 1
	and ISNULL(Aggregation_Value,0) <> 0

	-- Update SUM Aggregate
	UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) - ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) - ISNULL(@points,0) 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 2
	and ISNULL(Aggregation_Value,0) <> 0

	--Update AVG Aggregate
	UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 3
	and ISNULL(Aggregation_Value,0) <> 0

	
	-- Updating Choices for COUNT
	IF @questionType = 1
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when label = CAST(@points as varchar(5)) and aggregateValue > 0 then aggregateValue - 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		)
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END
	ELSE IF @questionType = 2
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when label = 'yes' and @yesOrNo = 1 and aggregateValue > 0 then aggregateValue - 1 
			when label = 'no' and @yesOrNo = 0 and aggregateValue > 0 then aggregateValue - 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		)
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END
	ELSE IF @questionType = 3
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when 
				(
					label = @choice 
					or
					(
						ISJSON(@choice) = 1
						and 
						exists
						(
							select 
							[value]
							from
							OPENJSON(@choice)
							where [value] = label
						)
					)
				)
				and aggregateValue > 0 
			then aggregateValue - 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		)
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END

	FETCH NEXT FROM evaluation_responses_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice
END

CLOSE evaluation_responses_delete_trg_cursor  
DEALLOCATE evaluation_responses_delete_trg_cursor 

GO
---- End of Script 8


/****** Object:  StoredProcedure [dbo].[GetJourneyReportByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetJourneyReportByUser]
GO
/****** Object:  StoredProcedure [dbo].[GetJourneyReportByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE  OR ALTER     PROCEDURE [dbo].[GetJourneyReportByUser]
	@journeyId INT,
	@takeCount INT = 0,
	@skipCount INT = 0,
	@totalUserCount INT OUTPUT  
AS
BEGIN

--set statistics time on
--set statistics io on

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL DROP TABLE #tblUserIds
--IF OBJECT_ID('tempdb..#tblJourneyModuleIds') IS NOT NULL DROP TABLE #tblJourneyModuleIds
--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL DROP TABLE #tblActivityScoresView
--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL DROP TABLE #tblUdfDetails
--DECLARE @journeyId INT = 21

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL
--    DROP TABLE #tblUserIds

--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL
--    DROP TABLE #tblUdfDetails

--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL
--    DROP TABLE #tblActivityScoresView

CREATE TABLE #tblUserDetail
(
User_Id INT
)

CREATE TABLE #tblJourneyModuleIds
(
 module_id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL,
Result NVARCHAR(20)
)

CREATE TABLE #tblTempResults
(
UserId INT,
journeyModuleCount INT,
SkillCount INT,
ModuleCount INT,
ParticipationCount INT,
CompletionCount INT,
AssesmentCount INT,
AssesmentUserCount INT,
PassCount INT,
AverageScore INT
)

IF @takeCount > 0
BEGIN
INSERT INTO #tblUserDetail
	SELECT Users.User_Id from Journey_Users 
	JOIN Users on Journey_Users.User_Id = Users.User_Id
	where Journey_Id = @journeyId
	order by Users.User_Id
OFFSET @skipCount ROWS FETCH NEXT @takeCount ROWS ONLY
END
ELSE
BEGIN
INSERT INTO #tblUserDetail
	SELECT Users.User_Id  from Journey_Users 
	JOIN Users on Journey_Users.User_Id = Users.User_Id
	where Journey_Id = @journeyId
	order by Users.User_Id
END


INSERT INTO #tblJourneyModuleIds
   Select distinct Module_Id from Journey_Modules jm
   where jm.Journey_Id = @journeyId and Order_No != 0 and Order_No is not null 

SET @totalUserCount = (Select count(User_id) from Journey_Users 
						where Journey_Id = @journeyId);

insert into #tblActivityScoresView
select * from ActivityScores_View
where UserId in
(
	select User_Id from #tblUserDetail
)

INSERT INTO #tblTempResults
select #tblUserDetail.User_Id as UserId,
 (select count(*) from #tblJourneyModuleIds) as journeyModuleCount,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where 
	User_Id = User_Id AND 
	EXISTS
	(
		SELECT M.Module_ID from Modules M 
		WHERE M.Module_ID IN (select * from #tblJourneyModuleIds) AND
		M.Skill_Id = Skill_Users_Mapping.Skill_Id and 
		(M.Module_State in (2,4)  or (M.Module_Type = 4 and M.Module_State in (2,3)) 
		or (M.Module_Type =  2 and M.Module_State = 1)) 
	)
) as SkillCount,
(
	select count(distinct Module_Audiences.Module_ID) from Module_Audiences 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds)
	AND User_Id = #tblUserDetail.User_Id AND (Modules.Module_State in (2,4)  
	or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or
	(Modules.Module_Type =  2 and Modules.Module_State = 1)) 
) as ModuleCount,
(
	select COUNT(Module_ID) from
	(
		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 1 and Module_Audiences.User_Id =  #tblUserDetail.User_Id 
			
		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type IN (2,3)
		AND Module_Audiences.Completion_Percentage > 0
		AND User_Id =  #tblUserDetail.User_Id 

		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 4
		AND Module_Audiences.Is_Complete = 1
		AND User_Id =  #tblUserDetail.User_Id 
	)a
) as ParticipationCount,
(
	SELECT COUNT(distinct Module_Audiences.Module_ID) FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id =  #tblUserDetail.User_Id 
) as CompletionCount,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
	where User_Id =  #tblUserDetail.User_Id 
	and Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
	((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
) as AssesmentCount,
1 as AssesmentUserCount,
ISNULL
(
(
	SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Result = 'Pass'
	AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
),0) as PassCount,
ISNULL
(
(
	SELECT AVG(UserScorePercentage) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
),0) as AverageScore
from #tblUserDetail
order by #tblUserDetail.User_Id


Select UserId,
Users.User_Name userName,
Users.Display_Name userFullName,
journeyModuleCount,
SkillCount,
ModuleCount,
CASE WHEN 
ModuleCount > 0 THEN CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2))
ELSE 0 END as ParticipationCount,
CASE WHEN 
ModuleCount > 0 THEN CAST(((CAST(CompletionCount AS FLOAT)/ CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2))
ELSE 0 END as CompletionCount,
AssesmentCount,
AssesmentUserCount  ,
case WHEN
AssesmentCount > 0 THEN CAST((CAST(PassCount AS FLOAT) / CAST(AssesmentCount AS FLOAT)) * 100 AS DECIMAL(18,2))
ELSE 0 END as PassCount,
AverageScore   from #tblTempResults
INNER JOIN Users ON Users.User_Id = #tblTempResults.UserId
END

GO
---- End of Script 9


CREATE OR ALTER PROCEDURE [dbo].[GetLearnerAnalytics]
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
	@adminUserId INT,
	@fetchTotalUserCount BIT,
	@moduleType INT,
	@partnerId INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@fetchCompletionDetails BIT,
	@fetchSkillCount BIT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fetchAssesmentResult BIT,
	@fetchParticipationDetails BIT,
	@isReport BIT,
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@journeyId INT = null,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null,
    @includeJourneyNotStartedUsers bit = 0,
	@includeStartAndEndDateForJourney bit = 0,
	@details BIT,
	@userIds NVARCHAR(MAX) = null,
	@datePeriodType INT = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null,
	@teamFilterIds nvarchar(MAX)= null

AS

BEGIN

-- DROP TABLE IF EXISTS #tblUserSkillDetails
-- DROP TABLE IF EXISTS #tblUserManagerDetails
-- DROP TABLE IF EXISTS #tblEligibleUserIds
-- DROP TABLE IF EXISTS #tblFilteredUserIds
-- DROP TABLE IF EXISTS #tblFilteredModuleIds
-- DROP TABLE IF EXISTS #tblActivityScoresView
-- DROP TABLE IF EXISTS #tblModuleAudienceDetailsByUserId
-- DROP TABLE IF EXISTS #tblModuleParticipationCount
-- DROP TABLE IF EXISTS #tblModuleAssesmentCount
-- DROP TABLE IF EXISTS #tblModuleAssesmentDetail
-- DROP TABLE IF EXISTS #tblModuleAssesmentResult
-- DROP TABLE IF EXISTS #tblUserAssesmentCount
-- DROP TABLE IF EXISTS #tblPaginatedUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @ModuleAudienceDetailsByUserIdQuery NVARCHAR(MAX)
DECLARE @UserSkillDetailsQuery NVARCHAR(MAX)
DECLARE @ModuleParticipationCountQuery NVARCHAR(MAX)
DECLARE @ModuleUserAssesmentCountQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentDetailQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentResultQuery NVARCHAR(MAX)
DECLARE @offSetQuery NVARCHAR(MAX)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX)
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)

DECLARE @ModuleAttributeNames NVARCHAR(MAX)
DECLARE @ModuleAttributeAggregateColumns NVARCHAR(MAX)
DECLARE @ModuleAttributeSubQueries NVARCHAR(MAX)
DECLARE @ModuleAttributTableColumns NVARCHAR(MAX)

declare @moduleAudienceFilter NVARCHAR(MAX)
DECLARE @journeyTypeQuery NVARCHAR(MAX)
DECLARE @journeyFilter NVARCHAR(MAX)
DECLARE @applyDateFilterOn NVARCHAR(MAX) 
SET @applyDateFilterOn = ''

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;

    SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
END

IF @isReport = 1
BEGIN

	SELECT @ModuleAttributeNames= ISNULL(@ModuleAttributeNames + ',','') 
			   + QUOTENAME(Attribute_Name)
	FROM 
	(
		SELECT DISTINCT Attribute_Name,Attribute_Id FROM Module_Attribute_Definitions 
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	) AS columnNames;


	SELECT @ModuleAttributeAggregateColumns= ISNULL(@ModuleAttributeAggregateColumns + ',','') 
			   + colName
	FROM 
	(
		SELECT DISTINCT CONCAT('SUM(attributeValue',Attribute_Id,')') as colName,Attribute_Id FROM Module_Attribute_Definitions 
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	) AS columnNames;

	SELECT @ModuleAttributeSubQueries= ISNULL(@ModuleAttributeSubQueries + ',','') 
			   + colName
	FROM 
	(
		SELECT DISTINCT
		'
			(
				select TOP 1 TRY_PARSE(Attribute_Value as DECIMAL(18,2)) from Module_Attribute_Values where 
				Module_Id = Module_Audiences_Copy.Module_ID
				and Attribute_Id = ' + cast(Attribute_Id as varchar(10)) + '
			) as attributeValue' + cast(Attribute_Id as varchar(10))
		as colName,Attribute_Id FROM Module_Attribute_Definitions 
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	) AS columnNames;

	SELECT @ModuleAttributTableColumns= ISNULL(@ModuleAttributTableColumns + ',','') 
			+ columnName 
	FROM 
	(
		SELECT DISTINCT QUOTENAME(Attribute_Name) + ' DECIMAL(18,2)' as columnName,Attribute_Id FROM Module_Attribute_Definitions
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	)
	AS columnNames;

END

CREATE TABLE #tblUserSkillDetails
(
User_Id INT,
TotalCount INT,
SkillCount INT
)


CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)

CREATE TABLE #tblEligibleUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblEligibleUserIds ON #tblEligibleUserIds (User_Id);

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(20)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId)

CREATE TABLE #tblModuleAudienceDetailsByUserId
(
User_Id INT,
TotalCount INT,
ModuleCount INT,
CompletionCount INT,
AvgCompletionPercentage DECIMAL(18,2),
CompletionRatio  DECIMAL(18,2),
)

CREATE TABLE #tblModuleAssesmentCount
(
Module_Id INT,
AssesmentCount INT
)

CREATE TABLE #tblUserAssesmentCount
(
User_Id INT,
TotalCount INT,
AssesmentCount INT
)

CREATE TABLE #tblModuleParticipationCount
(
User_Id INT,
TotalCount INT,
ParticipationCount INT
)

CREATE TABLE #tblModuleAssesmentDetail
(
User_Id INT,
TotalCount INT,
PassCount INT,
AverageScore DECIMAL(18,2)
)

CREATE TABLE #tblModuleAssesmentResult
(
User_Id INT,
TotalCount INT,
AssesmentResult NVARCHAR(MAX)
)

CREATE TABLE #tblPaginatedUserIds
(
	User_Id INT,
	TotalCount INT
)

CREATE TABLE #tblModuleAttributes
(
User_Id INT
)


IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,@userIds,null,null,null,@teamFilterIds
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds,null,null,null,@teamFilterIds
END

IF @details = 0 and @journeyId is not null
BEGIN
	SET @journeyFilter = 
	case when @isComplete is not null then ' Where Is_Complete = 1'
		 when @inProgress is not null then ' Where Learning_Items_Completed != 0 and Learning_Items_Count > Learning_Items_Completed'
		 when @notStarted is not null then ' Where Learning_Items_Completed = 0'
	else ''
		END

	SET @Query = N'select #tblFilteredUserIds.User_Id as userId from #tblFilteredUserIds 
	inner join Journey_User_Summary on #tblFilteredUserIds.User_Id = Journey_User_Summary.User_Id and Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(30))
	+ @journeyFilter
	EXEC(@Query)
END
ELSE
BEGIN

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
		N'
			 insert into #tblUserManagerDetails
			Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
			(select * from
			(
				select 
				Users.User_Id,
				Manager_Type_Name as Manager_Type_Name,     
				User_Managers.Manager_Id as Manager_Id
				from Users
				left join User_Managers on Users.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Id) FOR Manager_Type_Name in (' + @managerColumnName + ')
			) as PivotTable) as p1
			JOIN
			(select * from
			(
				select 
				Users.User_Id,
				case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
				User_Managers.Manager_Id as Manager_User_Id
				from Users
				left join User_Managers on Users.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @managerColumnUserName + ')
			) as PivotTable) as p2
			ON p1.User_Id = p2.User_Id
		'
	EXEC(@Query)
END

IF ISNULL(@datePeriodType, 0) = 1
BEGIN
	SET @applyDateFilterOn = 'Completed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 2
BEGIN
	SET @applyDateFilterOn = 'Last_Accessed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 3
BEGIN
	SET @applyDateFilterOn = 'Published_On'
END

SET @moduleAudienceFilter =
case when ((@isComplete is not null or @inProgress is not null or @notStarted is not null) and @journeyId is null) or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null and @journeyId is null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null and @journeyId is null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null and @journeyId is null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) = 0, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) != 0, '
	(
		( ' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and ' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

SET @ModuleAudienceDetailsByUserIdQuery = N'
select
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Module_Audiences_Copy.Module_Id) as ModuleCount'
+
case when @fetchCompletionDetails = 1 then
',
COUNT
(
	DISTINCT
	(
		case when Is_Complete = 1 then Module_Audiences_Copy.Module_Id else null end
	)
) as CompletionCount,
AVG(Completion_Percentage) as AvgCompletionPercentage,
AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as CompletionRatio
'
else
',null,null,null'
end
+
' from
Module_Audiences_Copy
inner join #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ ' 
group by Module_Audiences_Copy.User_Id
'

SET @UserSkillDetailsQuery = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Skill_Users_Mapping.Skill_Id) as SkillCount 
from 
Module_Audiences_Copy
inner join #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id 
inner join Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
left join Skill_Users_Mapping  on Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Module_Audiences_Copy.User_Id = Skill_Users_Mapping .User_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'

SET @ModuleParticipationCountQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case 
			when Module_Type = 1 and isParticipated = 1 then Module_Audiences_Copy.Module_Id
			when  Modules.Module_Type IN (2,3) and Module_Audiences_Copy.Completion_Percentage > 0 then Module_Audiences_Copy.Module_Id
			when Modules.Module_Type = 4 and Module_Audiences_Copy.Is_Complete = 1 then Module_Audiences_Copy.Module_Id
			else null
		end
	)
) as ParticipationCount
from Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences_Copy.Module_Id = Module_Activities_Mapping.Module_Id
OUTER APPLY ( select TOP 1 cast(1 as bit) as isParticipated from Learner_Activity_Analytics where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = Module_Audiences_Copy.User_ID) la 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'

SET @ModuleUserAssesmentCountQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
SUM(AssesmentCount) as AssesmentCount
from Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
LEFT JOIN #tblModuleAssesmentCount on  Module_Audiences_Copy.Module_Id = #tblModuleAssesmentCount.Module_Id
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'


SET @ModuleAssesmentDetailQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
	)
) as PassCount,
AVG(UserScorePercentage) as AverageScore
from  Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences_Copy.Module_Id = Module_Activities_Mapping.Module_Id 
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences_Copy.User_Id = #tblActivityScoresView.UserId
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'

SET @ModuleAssesmentResultQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or  Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
	MAX(Result)
else
	cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
end as AssesmentResult
from Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences_Copy.Module_Id = Module_Activities_Mapping.Module_Id
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences_Copy.User_Id = #tblActivityScoresView.UserId 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'

IF @fetchAssesmentDetail = 1 
BEGIN
	insert into #tblModuleAssesmentCount
	select 
	Modules.Module_Id,
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount
	FROM Modules 
	INNER JOIN Module_Activities_Mapping ON Modules.Module_ID = Module_Activities_Mapping.Module_ID 
	INNER JOIN #tblFilteredModuleIds on  Modules.Module_Id = #tblFilteredModuleIds.Module_Id
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
	group by Modules.Module_Id
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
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



SET  @orderBy = ISNULL(@orderBy,'UserName') 

IF @orderBy = 'UserName' or @orderBy = 'UserId' or @orderBy = 'Email' or @UdfSummaryColumnName like '%' + @orderBy + '%' or @ManagerColumnName like '%' + @orderBy + '%' or @ManagerColumnUserName like '%' + @orderBy + '%'
BEGIN
		IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
		BEGIN
			SET @orderBy = 'Users.Updated_On'
		END

		IF @orderBy = 'UserName'
		BEGIN
			SET @orderBy = 'Display_Name'
		END
		ELSE IF @orderBy = 'UserId'
		BEGIN
			SET @orderBy = 'User_Name'
		END
		ELSE IF @UdfSummaryColumnName like '%' + @orderBy + '%'
		BEGIN
			SET @orderBy = 
			(
				SELECT case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end FROM Organisation_Meta_Data_Definitions
				where  REPLACE(Field_Name,' ','_') = @orderBy
			)
		END

		SET @journeyFilter = 
		case when @journeyId is not null and @isComplete is not null then '(Journey_User_Summary.Is_Complete = 1)'
			 when @journeyId is not null and @inProgress is not null then '(Journey_User_Summary.Learning_Items_Completed != 0 and Journey_User_Summary.Learning_Items_Count > Journey_User_Summary.Learning_Items_Completed)'
			 when @journeyId is not null and @notStarted is not null then '(Journey_User_Summary.Learning_Items_Completed = 0)'
		else ''
		END

		SET @Query = N'
			INSERT INTO #tblPaginatedUserIds
			select 
			Users.User_Id '
			+ IIF(@fetchTotalUserCount = 1 , ',COUNT(1) OVER() as TotalCount',',null') + '
			from
			Users 
			' + IIF(@UdfSummaryColumnName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
			' + IIF(@ManagerColumnName like '%' + QUOTENAME(@orderBy) + '%' or @ManagerColumnUserName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
			where Users.User_Id in
			(
				select
				#tblFilteredUserIds.User_Id
				from #tblFilteredUserIds
				'+CASE WHEN @includeJourneyNotStartedUsers = 1 THEN
				'left outer join Module_Audiences_Copy on Module_Audiences_Copy.User_Id = #tblFilteredUserIds.User_Id
				left outer join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id'
				ELSE 'inner join Module_Audiences_Copy on Module_Audiences_Copy.User_Id = #tblFilteredUserIds.User_Id
				inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id' END 
				+ 
				IIF(@journeyId is not null and(@isComplete is not null or @inProgress is not null or @notStarted is not null),' join Journey_User_Summary on Journey_User_Summary.User_Id = #tblFilteredUserIds.User_Id and Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(30))+ ' ','')
				+ 
				case when @fromTimePeriod is not null or @toTimePeriod is not null then
				'
				OUTER APPLY
				(
					select
					MAX(Start_Time) as Latest_Activity_On
					from Module_Activities_Mapping
					INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
					where Module_Id = Module_Audiences_Copy.Module_Id
				) learnerActivityAnalytics 
				'
				else
				''
				end

				+ ' ' + IIF(@journeyFilter = '', @moduleAudienceFilter, IIF(@moduleAudienceFilter='','where '+ @journeyFilter, @moduleAudienceFilter + ' and ' + @journeyFilter))
				+ '
			)
			order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
			'

			EXEC(@Query)
END

SET @offSetQuery = N'
order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
'

IF @ModuleAttributeNames is not null
BEGIN
	SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @ModuleAttributTableColumns
	EXEC(@Query)

	SET @Query = 
	'
	insert into #tblModuleAttributes
	select 
	User_Id,
	' + @ModuleAttributeAggregateColumns + '
	from
	(
		select
		Module_Audiences_Copy.User_Id,
		' + @ModuleAttributeSubQueries + '
		from
		Module_Audiences_Copy
		inner join #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
		inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id 
	) a
	group by User_Id
	'

	EXEC(@Query)
END

IF 'ModuleCount,CompletionCount,AvgCompletionPercentage,CompletionRatio,SkillCount,ParticipationCount,AssesmentCount,PassCount,AverageScore,AssesmentResult' like '%' + @orderBy + '%'
BEGIN
	DECLARE @offsetFilterQuery NVARCHAR(MAX)
	IF @orderBy = 'ModuleCount' or @orderBy = 'CompletionCount' or @orderBy = 'AvgCompletionPercentage' or @orderBy = 'CompletionRatio'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAudienceDetailsByUserIdQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'SkillCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@UserSkillDetailsQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'ParticipationCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleParticipationCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleUserAssesmentCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'PassCount' or @orderBy = 'AverageScore'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentDetailQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentResult'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentResultQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END


	SET @Query = N'
	INSERT INTO #tblPaginatedUserIds 
	select User_Id,
	TotalCount
	from 
	(
		' + @offsetFilterQuery + @offSetQuery
	+')a'

	EXEC(@Query)
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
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
	inner join #tblPaginatedUserIds  on ActivityScores_View.UserId = #tblPaginatedUserIds.User_Id
END	


SET @Query = N'
insert into #tblModuleAudienceDetailsByUserId'
+ @ModuleAudienceDetailsByUserIdQuery
EXEC(@Query)

IF @fetchSkillCount = 1
BEGIN
	SET @Query = N'
	insert into #tblUserSkillDetails'
	+ @UserSkillDetailsQuery
	EXEC(@Query)
END

IF @fetchParticipationDetails = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleParticipationCount'
	+ @ModuleParticipationCountQuery
	EXEC(@Query)
END



IF @fetchAssesmentDetail = 1 
BEGIN

	SET @Query = N'
	insert into #tblUserAssesmentCount'
	+ @ModuleUserAssesmentCountQuery

	EXEC(@Query)

	SET @Query = N'
	insert into #tblModuleAssesmentDetail'
	+ @ModuleAssesmentDetailQuery

	EXEC(@Query)

END

IF @fetchAssesmentResult = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleAssesmentResult'
	+ @ModuleAssesmentResultQuery

	EXEC(@Query)

END

IF @includeStartAndEndDateForJourney = 1 AND @journeyId IS NOT NULL
BEGIN
	
	DECLARE @journeyModuleCount INT
	SET @journeyModuleCount = (Select Count(1) from Journey_modules where journey_id = @journeyId)
	CREATE TABLE #tmpUserJourneyDetails
	(
		userId INT,
		journeyStartDate DATETIME,
		journeyEndDate DATETIME,
		isJourneyCompleted bit
	)

	INSERT INTO #tmpUserJourneyDetails
	SELECT
	tpui.User_Id,
	CAST(SWITCHOFFSET(MIN(ma.Started_On),ISNULL(@timezoneOffsetInMins,330)) AS DATETIME)  as startDate,
	CAST(SWITCHOFFSET(MAX(ma.Completed_On),ISNULL(@timezoneOffsetInMins,330)) AS DATETIME)  as endDate,
	CASE WHEN count(ma.Is_Complete) = @journeyModuleCount THEN 1 ELSE 0 END 
	FROM
	#tblPaginatedUserIds tpui
	INNER JOIN Journey_Users ju ON ju.user_id = tpui.user_id
	INNER JOIN Journey_modules jm on ju.journey_id = jm.journey_id
	LEFT JOIN Module_Audiences_Copy ma on ju.user_Id = ma.user_id and jm.module_id = ma.module_id
	WHERE ju.journey_Id = @journeyId
	Group By tpui.user_Id 
END


DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

DECLARE @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]')
DECLARE @aliasUserId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserId','[User Id]')
DECLARE @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Name]')
DECLARE @aliasModuleCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleCount','['+@moduleTerminology+' Count]')
DECLARE @aliasSkillCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillCount','['+@skillTerminology+' Count]')
DECLARE @aliasParticipationCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationCount','[Participation Count]')
DECLARE @aliasCompletionCount varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CompletionCount','[Completed '+@moduleTerminology+' Count]')
DECLARE @aliasAvgCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AvgCompletionPercentage','[Avg Completion Percentage]')
DECLARE @aliasCompletionRatio varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionRatio','[Completion Ratio]')
DECLARE @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assesment Count]')
DECLARE @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
DECLARE @aliasPassCountPercent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassPercent','[Pass %]')
DECLARE @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
DECLARE @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
DECLARE @aliasJourneyModulesCount varchar(100) = IIF(ISNULL(@isReport,0) = 0, 'JourneyModulesCount','['+@journeyTerminology+' '+@moduleTerminology+' Count]')
DECLARE @aliasParticipationAvg varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationPercent','[Participation %]')
DECLARE @aliasStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartDate','[Start Date]')
DECLARE @aliasEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EndDate','[End Date]')
DECLARE @aliasJourneyType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'JourneyType','['+@journeyTerminology+' Type]')

IF @journeyId IS NOT NULL
BEGIN 
	DECLARE @journeyAssignmentType INT = (SELECT JSON_VALUE(Journey_MetaData,'$.assignmentType') FROM Learner_Journeys where Journey_Id = @journeyId)
	DECLARE @journeyAssignmentFlow INT = (SELECT JSON_VALUE(Journey_MetaData,'$.assignmentFlow') FROM Learner_Journeys where Journey_Id = @journeyId)
	IF(@journeyAssignmentType = 2)
	BEGIN
		IF(@journeyAssignmentFlow = 1)
		BEGIN
			SET @journeyTypeQuery = ',''Flexible '+@journeyTerminology+''' AS '+@aliasJourneyType
		END
		ELSE 
		BEGIN
			SET @journeyTypeQuery = ',''Rigid '+@journeyTerminology+''' AS '+@aliasJourneyType
		END
	END
	ELSE 
	BEGIN
		SET @journeyTypeQuery = ',''Assign all together'' AS '+@aliasJourneyType
	END
END

DECLARE @journeyModulesCount INT
SET @journeyModulesCount = 0

SET @journeyModulesCount = IIF(@journeyId is not null OR @journeyIds IS NOT NULL , (select count(1) from #tblFilteredModuleIds),0)


SET @Query = N'
SELECT  
' + IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as DbId,','') + '
User_Name as ' + @aliasUserId + ',Display_Name as ' + @aliasUserName + ',Email'
+ IIF(@journeyId is not null , @journeyTypeQuery,'')
+',ISNULL(ModuleCount,0) as ' + @aliasModuleCount 
+ IIF(@fetchTotalUserCount = 1 , ',#tblPaginatedUserIds.TotalCount as ' + @aliasTotalCount ,'') 
+ IIF(@journeyId is not null , ','+CAST(@journeyModulesCount as nvarchar(100))+' as ' + @aliasJourneyModulesCount ,'') 
+ IIF(@fetchSkillCount = 1, ',SkillCount as ' + @aliasSkillCount,'') 
+ IIF(@fetchParticipationDetails = 1 , (IIF(@journeyId IS NOT NULL,',IIF(ISNULL('+CAST(@journeyModulesCount as nvarchar(100))+',0) > 0,(CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ISNULL('+CAST(@journeyModulesCount as nvarchar(100))+',0) AS FLOAT)) * 100) AS DECIMAL(18,2))),0) as '+@aliasParticipationAvg,''))+IIF(@journeyId IS  NULL,',ParticipationCount as ' + @aliasParticipationCount,'') ,'') 
+ IIF(@includeStartAndEndDateForJourney = 1, ',#tmpUserJourneyDetails.journeyStartDate as ' + @aliasStartDate ,'') 
+ IIF(@includeStartAndEndDateForJourney = 1, ',CASE WHEN #tmpUserJourneyDetails.isJourneyCompleted = 1 THEN #tmpUserJourneyDetails.journeyEndDate ELSE null END as ' + @aliasEndDate ,'') 
+

case when @fetchCompletionDetails = 1 then
','+IIF(@journeyId is not null ,('CAST((CAST(ISNULL(CompletionCount,0) AS decimal(18,2))/(select count(1) from #tblFilteredModuleIds)*100) AS decimal(18,2))  as '),'ISNULL(AvgCompletionPercentage,0) as ') + @aliasAvgCompletionPercentage + ',
ISNULL(CompletionCount,0) as ' + @aliasCompletionCount +
CASE WHEN @journeyId IS NOT NULL THEN
''
ELSE 
',ISNULL(CompletionRatio,0) as ' + @aliasCompletionRatio 
END
else
''
end
+
case when @fetchAssesmentDetail = 1 then
',' +
'ISNULL(AssesmentCount,0) as ' + @aliasAssesmentCount +
IIF(@journeyId IS NULL,',ISNULL(PassCount,0) as ' + @aliasPassCount,'') +','+
IIF(@journeyId IS NOT NULL,'CASE WHEN ISNULL(AssesmentCount,0) > 0 THEN CAST((CAST(ISNULL(PassCount,0) AS FLOAT) / CAST(ISNULL(AssesmentCount,0) AS FLOAT)) * 100 AS DECIMAL(18,2)) ELSE 0 END as '+@aliasPassCountPercent+',','')
+'ISNULL(AverageScore,0) as ' + @aliasAverageScore
+ IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,'')
else
''
end
+ IIF(@ModuleAttributeNames is not null, ',' + @ModuleAttributeNames,'')
+ IIF(@ManagerHeaderColumnName <> '', ',' + @ManagerHeaderColumnName , '') 
+ IIF(@ManagerHeaderColumnUserName <> '', ',' + @ManagerHeaderColumnUserName , '') 
+ IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') 
+ ' FROM  #tblPaginatedUserIds
inner join Users on  #tblPaginatedUserIds.User_Id = Users.User_Id
'+CASE WHEN @includeJourneyNotStartedUsers = 1 THEN
'left outer join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id'
ELSE '
inner join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id' END
  + IIF(@fetchSkillCount = 1, 'LEFT JOIN #tblUserSkillDetails on Users.User_Id = #tblUserSkillDetails.User_Id','') + '
' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
' + IIF(@fetchUdfDetails = 1 , 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblUserAssesmentCount ON Users.User_Id = #tblUserAssesmentCount.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblModuleAssesmentDetail ON Users.User_Id = #tblModuleAssesmentDetail.User_Id','') + '
' + IIF(@fetchAssesmentResult = 1 , 'LEFT JOIN #tblModuleAssesmentResult ON Users.User_Id = #tblModuleAssesmentResult.User_Id','') + '
' + IIF(@fetchParticipationDetails = 1 , 'LEFT JOIN #tblModuleParticipationCount ON Users.User_Id = #tblModuleParticipationCount.User_Id','') + '
' + IIF(@ModuleAttributeNames is not null , 'LEFT JOIN #tblModuleAttributes on Users.User_Id = #tblModuleAttributes.User_Id','') + '
' + IIF(@includeStartAndEndDateForJourney = 1 , 'INNER JOIN #tmpUserJourneyDetails ON Users.User_Id = #tmpUserJourneyDetails.userId','') + '
'
+
'
order by ' + ISNULL(@orderBy,'UserName') + ' '  + ISNULL(@orderByType,'asc ') + '
'
EXEC(@Query)
END
END

GO
---- End of Script 10


/****** Object:  StoredProcedure [dbo].[GetModuleCompletionDataForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetModuleCompletionDataForUser]
GO
/****** Object:  StoredProcedure [dbo].[GetModuleCompletionDataForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE    PROCEDURE [dbo].[GetModuleCompletionDataForUser]
	@userId INT,
	@programId INT,
	@skillId INT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@moduleUserId NVARCHAR(300),
	@fieldId INT,
	@fieldValue NVARCHAR(300),
	@offset INT,
	@fetchCount INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@getTotalUserCount BIT,
	@returnRows BIT,
	@totalUserCount INT OUTPUT

AS

BEGIN

--IF OBJECT_ID('tempdb..#tblUserDetails') IS NOT NULL
--    DROP TABLE #tblUserDetails

--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL
--    DROP TABLE #tblActivityScoresView

--IF OBJECT_ID('tempdb..#tblUserCount') IS NOT NULL
--    DROP TABLE #tblUserCount

--IF OBJECT_ID('tempdb..#tblModuleDetails') IS NOT NULL
--    DROP TABLE #tblModuleDetails

--IF OBJECT_ID('tempdb..#tblModuleDetailsForUser') IS NOT NULL
--    DROP TABLE #tblModuleDetailsForUser

--IF OBJECT_ID('tempdb..#tblUserManagerDetails') IS NOT NULL
--    DROP TABLE #tblUserManagerDetails

DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@userId));

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @TotalCountQuery AS NVARCHAR(MAX)

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
       + QUOTENAME(Manager_Type_Name)
FROM (SELECT DISTINCT Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
Status NVARCHAR(20)
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(20)
)

CREATE TABLE #tblUserCount
(
	UserCount INT
)

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Estimated_Duration DECIMAL(18,2),
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblModuleDetailsForUser
(
Module_Id INT,
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
[User Status] NVARCHAR(20),
Program_Name NVARCHAR(300),
Skill_Name NVARCHAR(300),
Skill_Id NVARCHAR(300),
Module_Name NVARCHAR(300),
Module_Type INT,
Type_Name NVARCHAR(300),
Enrollment_Type INT,
Completion_Percentage FLOAT,
Module_LessonId INT,
Published_On DATETIME,
Started_On DATETIME,
Completed_On DATETIME,
Is_Complete BIT,
Program_Id INT,
[Assesment Count] INT,
[Assesment Passed] INT,
AverageScore DECIMAL(5,2),
[Actual Time Spent]  DECIMAL(18,2)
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
		case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as Status,
		Organisation_Meta_Data_Definitions.Field_Name as fieldName,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where User_Status != 2
	) as sourcetable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable

'
EXEC(@Query)

IF @ManagerColumnName IS NOT NULL
BEGIN

	CREATE TABLE #tblUserManagerDetails
	(
	User_Id INT
	)

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name,
		
			(
				select Display_Name from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from Users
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
	case when Module_Type = 1 then
	(
		select cast(cast(SUM(Estimated_Duration) as decimal)/60 as decimal(18,2)) from Activities
		where Activity_Id in
		(
			select Activity_Id from Module_Activities_Mapping where Module_Id = Modules.Module_Id
		)
	)
	else null
	end
) as [Estimated_Duration],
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


IF @ManagerColumnName IS NOT NULL
BEGIN
	SET @Query = 'ALTER TABLE #tblModuleDetailsForUser ADD ' + @ManagerTableColumns
	EXEC(@Query)
END



SET @Query = 'ALTER TABLE #tblModuleDetailsForUser ADD ' + @TableColumns

EXEC(@Query)

IF @returnRows = 1
BEGIN 
	SET @Query =
	N'
		insert into #tblModuleDetailsForUser
		select 
		Modules.Module_ID,
		Module_Audiences.User_Id,
		First_Name,
		Last_Name,
		User_Name,
		Status,
		Program_Name,
		Skill_Name,
		Skills.SKill_Id,
		Module_Name,
		Modules.Module_Type,
		Type_Name,
		Enrollment_Type, 
		Completion_Percentage ,
		Module_LessonId,
		Published_On,
		(
			case when Modules.Module_Type = 1 then
				(
					select MIN(Start_Time) from Learner_Activity_Analytics
					INNER JOIN Module_Activities_Mapping ON Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
					WHERE Module_Activities_Mapping.Module_Id = Modules.Module_Id
					AND Learner_Activity_Analytics.User_Id = #tblUserDetails.User_Id 
				)
			else
			null
			end
		) as Started_On,
		Completed_On,
		Is_Complete,
		Programs.Program_Id,
		(
			SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
			INNER JOIN Modules M on Module_Audiences.Module_ID = M.Module_ID
			where User_Id = #tblUserDetails.User_Id 
			AND M.Module_ID = Modules.Module_ID
			and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
		) as [Assesment Count],
		(
			SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
			INNER JOIN Modules M On Module_Audiences.Module_ID = M.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
			INNER JOIN #tblModuleDetails on  M.Module_ID = #tblModuleDetails.Module_ID
			WHERE M.Module_State in (2,4,3) 
			AND #tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + '
			AND ISNULL(#tblModuleDetails.Partner_Id,0) = ' + ISNULL( cast(@partnerId as varchar(50)),'ISNULL(#tblModuleDetails.Partner_Id,0)') + '
			AND M.Module_Type = ' + ISNULL( cast(@moduleType as varchar(50)),'M.Module_Type') + '
			AND #tblActivityScoresView.Result = ''Pass''
			AND Module_Audiences.User_Id = #tblUserDetails.User_Id 
			AND M.Module_ID = Modules.Module_ID
		)as [Assesment Passed],
		(
			SELECT AVG(UserScorePercentage) FROM Module_Audiences
			INNER JOIN Modules M On Module_Audiences.Module_ID = M.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
			INNER JOIN #tblModuleDetails on  M.Module_ID = #tblModuleDetails.Module_ID
			WHERE M.Module_State in (2,4,3) 
			AND #tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + '
			AND ISNULL(#tblModuleDetails.Partner_Id,0) = ' + ISNULL( cast(@partnerId as varchar(50)),'ISNULL(#tblModuleDetails.Partner_Id,0)') + '
			AND M.Module_Type = ' + ISNULL( cast(@moduleType as varchar(50)),'M.Module_Type') + '
			AND Module_Audiences.User_Id = #tblUserDetails.User_Id
			AND M.Module_ID = Modules.Module_ID 
		)  as AverageScore,
		(
			case when Modules.Module_Type = 1 then
			(
				select cast(SUM(DATEDIFF(MINUTE,Start_Time,End_Time)) as decimal(18,2)) from Learner_Activity_Analytics
				where Activity_Id in
				(
					select Activity_Id from Module_Activities_Mapping where Module_Id = Modules.Module_Id
				) and User_Id = #tblUserDetails.User_Id
			)
			else null
			end
		)
		as [Actual Time Spent],
		' + IIF(@ManagerColumnName is not null,@ManagerColumnName + ',','') + '
		' + @ColumnName + '
		from Module_Audiences
		inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
		inner join Skills on Modules.Skill_Id = Skills.Skill_Id
		inner join Programs on Skills.Program_Id = Programs.Program_Id
		inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
		inner join #tblUserDetails on Module_Audiences.User_Id = #tblUserDetails.User_Id
		inner join #tblModuleDetails on Modules.Module_Id = #tblModuleDetails.Module_Id
		' + IIF(@ManagerColumnName is not null,'inner join #tblUserManagerDetails on Module_Audiences.User_Id = #tblUserManagerDetails.User_Id','') + '
		where
		(Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3))) and
		#tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + ' and
		(
			' + ISNULL( cast(@partnerId as varchar(20)),'0') + ' = 0
			or
			#tblModuleDetails.Partner_Id = ' + ISNULL( cast(@partnerId as varchar(50)),'#tblModuleDetails.Partner_Id') + '
		) and
	(
		' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
		OR
		Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + cast(@userId as varchar(20)) + '))
	) and
	(
		' + ISNULL( cast(@programId as varchar(20)),'0') + ' = 0
		or
		Programs.Program_Id = ' + ISNULL( cast(@programId as varchar(20)),'0') + '
	) and
	(
		' + ISNULL( cast(@skillId as varchar(20)),'0') + ' = 0
		or
		SKills.Skill_Id = ' + ISNULL( cast(@skillId as varchar(20)),'0') + '
	) and
	(
		' + ISNULL( cast(@isComplete as varchar(20)),'0') + ' = 0
		or
		(Is_Complete = 1 and Completion_Percentage > 0)
	) and
	(
		' + ISNULL( cast(@inProgress as varchar(20)),'0') + ' = 0
		or
		(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	) and
	(
		' + ISNULL( cast(@notStarted as varchar(20)),'0') + ' = 0
		or
		(Is_Complete = 0 and Completion_Percentage = 0)
	) and 
	(
		' + ISNULL( cast(@fieldId as varchar(20)),'0') + ' = 0
		or
		Module_Audiences.User_Id in 
		(
			select distinct User_Id as userId from User_Meta_Data 
			where Field_Id = ' + ISNULL(cast(@fieldId as varchar(100)),'0') + ' and
			 Field_Value = ''' + ISNULL(@fieldValue,'0') + '''
		)
	)
	and 
	(
		''' + ISNULL( cast(@moduleUserId as varchar(300)),'0') + ''' = ''0''
		or
		User_Name =  ''' + ISNULL( cast(@moduleUserId as varchar(300)),'0') + '''
	) 
		order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	' 
	print @Query

	EXEC(@Query)

	SET @Query = 
	N'
	select 
	Display_Name as [User Name],
	User_Name as [User Id],
	[User Status],
	Program_Name as [Program Name],
	Skill_Name as [Skill Name],
	Module_Name as [Module],
	#tblModuleDetails.Module_Type as [Module Type],
	(
		case
			when Enrollment_Type = 1 then ''Push Enrollment''
			when Enrollment_Type = 2 then ''Self Enrolled''
			when Enrollment_Type = 3 then ''Manager Enrolled''
		end
	) as [Enrollment Type],
	(
		case when (Is_Complete = 1 and Completion_Percentage > 0)
		then ''Completed''
		when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
		then ''In Progress''
		else
		''Not Started''
		end
	) 
	as [Module Status],
	Published_On as [Enrolled On],
	Started_On as [Started On],
	[Actual Time Spent] as [Actual Time Spent (in minutes)],
	Completion_Percentage as [Completion Level],
	Completed_On as [Completed On],
	[Assesment Count],
	[Assesment Passed],
	AverageScore,
	Primary_Tag as [Primary Tag],
	Secondary_Tag as [Secondary Tag],
	' + IIF(@ManagerColumnName is not null,@ManagerColumnName + ',','') + '
	' + @ColumnName + '
	from #tblModuleDetailsForUser
	inner join #tblModuleDetails on #tblModuleDetailsForUser.Module_Id = #tblModuleDetails.Module_Id 
	order by Display_Name,Module_Name
	'

	EXEC(@Query)
END




SET @TotalCountQuery =  
N' 
 select 
	Count(1) moduleCount
	from Module_Audiences
	inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id 
	inner join Skills on Modules.Skill_Id = Skills.Skill_Id
	inner join Programs on Skills.Program_Id = Programs.Program_Id
	inner join #tblUserDetails on Module_Audiences.User_Id = #tblUserDetails.User_Id
	inner join #tblModuleDetails on Modules.Module_Id = #tblModuleDetails.Module_Id
	' + IIF(@ManagerColumnName is not null,'inner join #tblUserManagerDetails on Module_Audiences.User_Id = #tblUserManagerDetails.User_Id','') + '
	where 
(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + cast(@userId as varchar(20)) + '))
) and
(
	' + ISNULL( cast(@programId as varchar(20)),'0') + ' = 0
	or
	Programs.Program_Id = ' + ISNULL( cast(@programId as varchar(20)),'0') + '
) and
(
	' + ISNULL( cast(@skillId as varchar(20)),'0') + ' = 0
	or
	SKills.Skill_Id = ' + ISNULL( cast(@skillId as varchar(20)),'0') + '
) and 
(
	' + ISNULL( cast(@isComplete as varchar(20)),'0') + ' = 0
	or
	(Is_Complete = 1 and Completion_Percentage > 0)
) and
(
	' + ISNULL( cast(@inProgress as varchar(20)),'0') + ' = 0
	or
	(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
) and
(
	' + ISNULL( cast(@notStarted as varchar(20)),'0') + ' = 0
	or
	(Is_Complete = 0 and Completion_Percentage = 0)
) and 
(
	' + ISNULL( cast(@fieldId as varchar(20)),'0') + ' = 0
	or
	Module_Audiences.User_Id in 
	(
		select distinct User_Id as userId from User_Meta_Data 
		where Field_Id = ' + ISNULL(cast(@fieldId as varchar(100)),'0') + ' and
		 Field_Value = ''' + ISNULL(@fieldValue,'0') + '''
	) 
) and 
(
	''' + ISNULL( cast(@moduleUserId as varchar(20)),'0') + ''' = ''0''
	or
	User_Name =  ''' + ISNULL( cast(@moduleUserId as varchar(20)),'0') + '''
) and
	(Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3))) and
	#tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + ' and
	(
		' + ISNULL( cast(@partnerId as varchar(20)),'0') + ' = 0
		or
		#tblModuleDetails.Partner_Id = ' + ISNULL( cast(@partnerId as varchar(50)),'#tblModuleDetails.Partner_Id') + '
	)'

IF @getTotalUserCount = 1 
BEGIN

	insert into #tblUserCount
	EXEC(@TotalCountQuery)

	SET @totalUserCount = (select UserCount from #tblUserCount)
END

print @totalUserCount




END


GO
---- End of Script 11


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
		
	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO
---- End of Script 12


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetAllModulesByIds]    
	@userId int,
	@moduleIds NVARCHAR(MAX),
	@isLearner bit
AS  
      
BEGIN

	DROP TABLE IF EXISTS #tblModuleIds
	CREATE TABLE #tblModuleIds
	(
		moduleId int
	)

	INSERT INTO #tblModuleIds
	SELECT value FROM OPENJSON(@moduleIds)

	DECLARE @query nvarchar(max) = N'
		SELECT DISTINCT
			CAST(m.Module_Id as INT) as moduleId,
			CAST(m.Module_State as INT) as state,
			CAST(m.Skill_Id as INT) as skillId,
			s.Skill_Name as skillName,
			CAST(m.Module_Author as INT) as authorUserId,
			CAST(m.Module_Publish_Date as DATETIME) as publishDate,
			CAST(m.Module_Due_Date as DATETIME) as moduleDueDate,
			CAST(m.Module_Type as INT) as moduleType,
			CAST(m.Average_Rating as DECIMAL(18,2)) as rating,
			CAST(m.Module_Image_Url as NVARCHAR(MAX)) as moduleImageUrl,
			CAST(m.Module_Activity_Count as INT) as activityCount,
			CAST(m.Module_Est_Time as INT) as estimatedTime,
			CAST(m.Module_Name as NVARCHAR(MAX)) as name,
			CAST((Select Count(1) From Module_Prerequisites where Module_Id = m.Module_Id) as INT) as preRequisiteCount,
			CAST((Select Count(1) From Module_Audiences where Module_Id = m.Module_Id and Is_Complete = 1) as INT) as completedLearnersCount,
			CAST((Select Count(1) From Module_Audiences where Module_Id = m.Module_Id) as INT) as allLearnersCount,
			CASE WHEN sm.User_Id IS NOT NULL THEN CAST(1 as bit) ELSE CAST(0 as bit) END as isEnrolledInSkill,
			CAST(ISNULL(sm.Current_Competency_Level,0) as INT) as targetCompetencyLevel,
			CAST(m.Module_LessonId as INT) as lessonId,
			CAST(m.Module_Metadata as NVARCHAR(MAX)) as metaInformation,
			'+IIF(@isLearner = 1,'
					CASE WHEN ma.Module_Id IS NOT NULL THEN CAST(1 as bit) ELSE CAST(0 as bit) END as isEnrolledAlready,
					ISNULL(ma.Participation_Log,'''') participationLog,
					ISNULL(ma.Audience_Metadata,'''') as audienceMeta,
					ma.Started_On as startedOn,
					CAST(ISNULL(ma.Enrollment_Type,0) as INT) as enrollmentType,
					CAST(ma.Is_Complete as BIT) as isComplete,
					ma.Completed_On as completedOn,
					ISNULL(ma.Completion_Percentage,0) as completionPercentage,
					ma.Completion_Due_Date as completionDueDate,
			','')+'
			p.Program_Name as programName,
			CASE WHEN smmav.User_Id IS NOT NULL THEN CAST(1 as bit) ELSE CAST(0 as bit) END as isAccessible,
			mdv.Discoverability_Settings as discoverabilityData
		FROM Modules m
		INNER JOIN #tblModuleIds on #tblModuleIds.moduleId = m.Module_Id
		INNER JOIN Skills s on s.Skill_Id = m.Skill_Id
		INNER JOIN Programs p on p.Program_Id = s.Program_Id
		INNER JOIN Modules_Discoverability_View mdv on mdv.Module_Id = m.Module_Id
		'+IIF(@isLearner = 1, 'LEFT JOIN Module_Audiences ma on ma.Module_Id = m.Module_Id and ma.user_Id = '+CAST(@userId as NVARCHAR(max))+'','')+'
		LEFT JOIN Skill_Users_Mapping sm on sm.Skill_Id = s.Skill_Id and sm.User_Id = '+CAST(@userId as NVARCHAR(max))+' and User_Context_Id = 2
		LEFT JOIN Skill_Master_Modules_Accessibility_View smmav on smmav.Skill_Id = s.Skill_Id and smmav.Module_Id = m.Module_Id and smmav.User_Id = '+CAST(@userId as NVARCHAR(max))+'

	'

	EXEC(@query)

END

GO
---- End of Script 13


--Altering Group_Name column size to max if it is not set to max

IF COL_LENGTH('Evaluation_Questions', 'Group_Name') IS NOT NULL
BEGIN
   ALTER TABLE Evaluation_Questions ALTER COLUMN Group_Name NVARCHAR(max);
END
GO


IF COL_LENGTH('Evaluation_Questions_Deleted', 'Group_Name') IS NOT NULL
BEGIN
   ALTER TABLE Evaluation_Questions_Deleted ALTER COLUMN Group_Name NVARCHAR(max);
END
GO
---- End of Script 14


BEGIN TRANSACTION
BEGIN TRY

DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluatorUserId INT;

DROP TABLE IF EXISTS #temp_evaluation_aggregation

CREATE TABLE #temp_evaluation_aggregation
(
    Evaluation_Id INT,
    Evaluation_Run_Id INT,
    Evaluator_User_Id INT
)


INSERT INTO #temp_evaluation_aggregation (Evaluation_Id, Evaluation_Run_Id, Evaluator_User_Id)
SELECT DISTINCT ea.Evaluation_Id, ea.Evaluation_Run_Id, eau.Evaluator_User_Id
FROM Evaluation_Aggregations ea
JOIN Evaluations e ON ea.Evaluation_Id = e.Evaluation_Id
JOIN Evaluation_Audiences eau ON e.Evaluation_Id = eau.Evaluation_Id
JOIN Evaluation_Runs er ON e.Evaluation_Id = er.Evaluation_Id
WHERE e.evaluation_type = 3 AND e.Status = 1 
AND eau.Evaluation_Status = 1 
and ea.Evaluation_Run_Id = er.Evaluation_Run_Id 
and ea.Aggregation_Type = 1 and ea.Aggregation_Value > er.Audience_Completed


DECLARE evaluation_aggregation_update_cursor CURSOR FOR
SELECT DISTINCT Evaluation_Id, Evaluation_Run_Id FROM #temp_evaluation_aggregation;


OPEN evaluation_aggregation_update_cursor
FETCH NEXT FROM evaluation_aggregation_update_cursor INTO @evaluationId,@evaluationRunId

WHILE @@FETCH_STATUS = 0 
BEGIN
UPDATE ea SET Evaluation_Status = 0 FROM Evaluation_Audiences ea
JOIN #temp_evaluation_aggregation tmp ON ea.Evaluation_Id = tmp.Evaluation_Id
AND ea.Evaluation_Run_Id = tmp.Evaluation_Run_Id
AND ea.Evaluator_User_Id = tmp.Evaluator_User_Id
WHERE tmp.Evaluation_Id = @evaluationId AND tmp.Evaluation_Run_Id = @evaluationRunId;

Delete from Evaluation_Aggregations where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId

DECLARE @loopCounter INT = 1
WHILE @loopCounter <= 3

BEGIN

    INSERT INTO Evaluation_Aggregations
    (Evaluation_Id, Evaluation_Run_Id,Evaluation_Question_Id,External_Question_Id,
	Aggregation_Type,Aggregation_Value,Choices,Updated_On)
    select
	Evaluation_Id,@evaluationRunId,Evaluation_Question_Id,External_Question_Id,
	@loopCounter,0,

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

UPDATE ea SET Evaluation_Status = 1 FROM Evaluation_Audiences ea
JOIN #temp_evaluation_aggregation tmp ON ea.Evaluation_Id = tmp.Evaluation_Id
AND ea.Evaluation_Run_Id = tmp.Evaluation_Run_Id
AND ea.Evaluator_User_Id = tmp.Evaluator_User_Id
WHERE tmp.Evaluation_Id = @evaluationId AND tmp.Evaluation_Run_Id = @evaluationRunId;
FETCH NEXT FROM evaluation_aggregation_update_cursor INTO @evaluationId,@evaluationRunId
END

CLOSE evaluation_aggregation_update_cursor  
DEALLOCATE evaluation_aggregation_update_cursor 

COMMIT TRANSACTION
END TRY

BEGIN CATCH
ROLLBACK TRANSACTION
END CATCH

GO
---- End of Script 15


DECLARE @recommendationSkillGap NVARCHAR(max) =
N'{"id": 8,"value": "Based on your Skill Gap","iconCls": "icon-skill-gap","headerLbl": "Trending modules on your {term_skill_short_n}","subHeaderLbl": "TOP RECOMMENDATIONS BASED ON WHAT IS TRENDING ON YOUR {term_skill_short_n}"}'
;
DECLARE @skillAssessmentsEnabled BIT = ~Cast(
           (SELECT Isnull(Json_value(w.value, '$.disableSkillAssessments'), 0)
         FROM   application_settings
                CROSS apply Openjson(setting_value,
                            '$.learnerLandingPage.default.widgets') AS w
         WHERE  setting_id = 34
                AND Json_value(w.value, '$.componentId') =
                    'personalizedSkillsView'
		 ) AS BIT)

IF @skillAssessmentsEnabled = 1
  BEGIN
		DROP TABLE IF EXISTS #tbl
		create table #tbl
		(
			id INT,
			value nvarchar(max),
			iconCls nvarchar(max),
			headerLbl nvarchar(max),
			subHeaderLbl nvarchar(max)
		)

		Insert Into #tbl
		Select id,value,iconCls,headerLbl,subHeaderLbl from 
		OpenJSON((Select JSON_VALUE(Setting_Value,'$.learnerLandingPage.default.recommendationCategories') from Application_Settings where Setting_Id = 34))
		with (
				id INT,
				value nvarchar(max),
				iconCls nvarchar(max),
				headerLbl nvarchar(max),
				subHeaderLbl nvarchar(max)    
			)
		UNION 
		Select id,value,iconCls,headerLbl,subHeaderLbl from OPENJSON(@recommendationSkillGap)
		with (
				id INT,
				value nvarchar(max),
				iconCls nvarchar(max),
				headerLbl nvarchar(max),
				subHeaderLbl nvarchar(max)    
			)

		DECLARE @updatedRecommendationCategories NVARCHAR(MAX)
		SET @updatedRecommendationCategories= (
			Select * from #tbl for json path
		)
      UPDATE application_settings
      SET    setting_value = Json_modify(setting_value,
             '$.learnerLandingPage.default.recommendationCategories',
             @updatedRecommendationCategories)
      WHERE  setting_id = 34
  END
go 

---- End of Script 16

CREATE OR ALTER FUNCTION [dbo].[GetTimeSpentQuery](@inputJson NVARCHAR(MAX))  
RETURNS NVARCHAR(MAX)  
AS  
BEGIN  
  

-- @fetchType 1 = Pagination Details, 2 = Results  
DECLARE @fetchType INT   
DECLARE @moduleType INT 
DECLARE @activityType INT   
DECLARE @provider INT   
DECLARE @offset INT   
DECLARE @fetchCount INT 
DECLARE @orderBy NVARCHAR(50)   
DECLARE @orderByType NVARCHAR(50)  
DECLARE @fromTimePeriod DATETIME  
DECLARE @toTimePeriod DATETIME   
DECLARE @whereQuery nvarchar(max)  
DECLARE @isReport bit 
DECLARE @includeTotalCount bit 
DECLARE @timezoneOffsetInMins int  
DECLARE @isudFilter int   
DECLARE @hasUserFilter int  

SET @fetchType = JSON_VALUE(@inputJson, '$.fetchType')
SET @moduleType = JSON_VALUE(@inputJson, '$.moduleType')
SET @activityType = JSON_VALUE(@inputJson, '$.activityType')
SET @provider = JSON_VALUE(@inputJson, '$.provider')
SET @offset = JSON_VALUE(@inputJson, '$.offset')
SET @fetchCount = JSON_VALUE(@inputJson, '$.fetchCount')
SET @orderBy = JSON_VALUE(@inputJson, '$.orderBy')
SET @orderByType = JSON_VALUE(@inputJson, '$.orderByType')
SET @fromTimePeriod = JSON_VALUE(@inputJson, '$.fromTimePeriod')
SET @toTimePeriod = JSON_VALUE(@inputJson, '$.toTimePeriod')
SET @whereQuery = JSON_VALUE(@inputJson, '$.whereQuery')
SET @isReport = JSON_VALUE(@inputJson, '$.isReport')
SET @includeTotalCount = JSON_VALUE(@inputJson, '$.includeTotalCount')
SET @timezoneOffsetInMins = JSON_VALUE(@inputJson, '$.timezoneOffsetInMins')
SET @isudFilter = JSON_VALUE(@inputJson, '$.isudfFilter')
SET @hasUserFilter = JSON_VALUE(@inputJson, '$.hasUserFilter')

DECLARE @spSelectColumns NVARCHAR(MAX)  
DECLARE @spQuery NVARCHAR(MAX) 
DECLARE @iltQuery NVARCHAR(MAX)   
DECLARE @iltPrePostQuery NVARCHAR(MAX)   
DECLARE @moocQuery NVARCHAR(MAX)   
DECLARE @artifactQuery  NVARCHAR(MAX)  
DECLARE @liveQuery NVARCHAR(MAX)
DECLARE @userIdsFilterQuery nvarchar(max) 
declare @ManagerHeaderColumnName AS nvarchar(max);
declare @ManagerHeaderColumnUserName AS nvarchar(max);

SET @userIdsFilterQuery  = '';
SET @spQuery = ''  
SET @iltQuery = ''
SET @iltPrePostQuery = ''
SET @moocQuery = '' 
SET @artifactQuery = ''
SET @liveQuery = ''

DECLARE @Query NVARCHAR(MAX)  
DECLARE @udfSummaryColumnName NVARCHAR(MAX)  
DECLARE @udfSummaryFields NVARCHAR(MAX)  
DECLARE @isUdfOrderBy BIT   
DECLARE @managerColumnName nvarchar(max)  
DECLARE @managerColumnUserName nvarchar(max)  
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','')   
        + columnName  
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'MAX(Field_Value_' + cast(Field_ID as varchar(10)) else 'MAX(List_Item_Value_' + cast(Field_ID as varchar(10)) end + ') as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name
) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  


SELECT @udfSummaryFields = ISNULL(@udfSummaryFields + ',','')   
        + columnName  
FROM (SELECT Field_Id, IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
IF EXISTS(select value from string_split(@udfSummaryFields,',') where value = @orderBy)  
    SET @isUdfOrderBy = 1  

IF @isReport = 1  
BEGIN  
	 SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
				FROM   (SELECT '(select Display_Name from Users where User_Id = MAX(#tblUserManagerMapping.[' + Manager_Type_Name + ' User Id])) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
						FROM   Manager_Type_Definitions) AS columnNames;
	SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
				FROM   (SELECT '(select User_Name from Users where User_Id = MAX(#tblUserManagerMapping.[' + Manager_Type_Name + ' User Id])) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
						FROM   Manager_Type_Definitions) AS columnNames;
END  
  
declare @moduleTerminology VARCHAR(300) 
declare @artifactTerminology VARCHAR(300)
declare @spTerminology VARCHAR(300)
declare @iltTerminology VARCHAR(300)    
declare @moocTerminology VARCHAR(300) 
declare @liveTerminology VARCHAR(300)
declare @batchTerminology VARCHAR(300) 

SET @moduleTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')  
SET @artifactTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')  
SET @spTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')  
SET @iltTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')    
SET @moocTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  
SET @liveTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_live_module' and Language = 'en')  
SET @batchTerminology = 'Batch' 

  
declare @activityTypeHeaderAlias VARCHAR(300) 
declare @activityNameHeaderAlias VARCHAR(300)
declare @providerHeaderAlias VARCHAR(300) 
declare @moduleTypeHeaderAlias VARCHAR(300) 
declare @moduleNameHeaderAlias VARCHAR(300)
declare @activityStatusHeaderAlias VARCHAR(300) 
declare @durationHeaderAlias VARCHAR(300) 
declare @enrolledOnHeaderAlias VARCHAR(300) 
declare @completedOnHeaderAlias VARCHAR(300) 
declare @languageHeaderAlias VARCHAR(300)
declare @userIdAlias VARCHAR(300)
declare @userNameAlias VARCHAR(300) 
declare @emailAlias VARCHAR(300) 
declare @userStatusAlias VARCHAR(300) 

SET @activityTypeHeaderAlias = iif(@isReport = 1, '[Activity Type]', 'activityType')  
SET @activityNameHeaderAlias = iif(@isReport = 1, '[Activity Name]', 'activityName')  
SET @providerHeaderAlias = iif(@isReport = 1, '[Provider]', 'provider')  
SET @moduleTypeHeaderAlias = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')  
SET @moduleNameHeaderAlias = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')  
SET @activityStatusHeaderAlias = iif(@isReport = 1, '[Activity Status]', 'activityStatus')  
SET @durationHeaderAlias = iif(@isReport = 1, '[Duration (mins)]', 'duration')  
SET @enrolledOnHeaderAlias = iif(@isReport = 1, '[Enrolled On]', 'enrolledOn')  
SET @completedOnHeaderAlias = iif(@isReport = 1, '[Completed On]', 'completedOn')  
SET @languageHeaderAlias = iif(@isReport = 1, '[Language]', 'language')  
SET @userIdAlias = iif(@isReport = 1, '[User ID]', 'userId')  
SET @userNameAlias = iif(@isReport = 1, '[User Name]', 'userName')  
SET @emailAlias = iif(@isReport = 1, '[Email]', 'email')  
SET @userStatusAlias = iif(@isReport = 1, '[User Status]', 'userStatus')  


DECLARE @isArtifactAvailable bit 
SET @isArtifactAvailable  = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);  

declare @userDetailsColumns nvarchar(max)
declare @dummySelectQuery nvarchar(max) 
SET @userDetailsColumns = '' ;
SET @dummySelectQuery = '' ;


	set @userDetailsColumns = N'
		 null ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		 null  ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		 null ' + iif(@isReport = 1, '[Email]', 'email') + ',
		 null  ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
	'

	set @dummySelectQuery = N' 
		select top 0 
			' + @userDetailsColumns + '
			' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
			' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
			null ' + @languageHeaderAlias + ',
			null ' + @moduleNameHeaderAlias + ',
			null ' + @moduleTypeHeaderAlias + ',
			null ' + @providerHeaderAlias +',
			null ' + @activityTypeHeaderAlias + ',
			null ' + @activityNameHeaderAlias + ',
			null ' + @activityStatusHeaderAlias + ',
			null ' + @durationHeaderAlias + ',
			null timeSpent,
			null ' + @enrolledOnHeaderAlias + ',
			null ' + @completedOnHeaderAlias + '
			' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
		from Users
		LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
		' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
	'

IF isnull(@moduleType, 1) = 1  
BEGIN  
        SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Activities.Activity_Id as nvarchar(100)) as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'1 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @spTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',case   
            when Document_Activity_Details.Activity_Id is not null then  
                ''Go1 Activity''  
            else Constants_Activity_Types.Type_Name   
            end as ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1   
        then ''Completed''  
        else ''In Progress''  
        end as ' + @activityStatusHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(  
            sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
            IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                2 * MAX(Activities.Estimated_Duration)
            )
        ) / 60.0 as decimal(18,2)) timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
            sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
            2 * MAX(Activities.Estimated_Duration)  
        ) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
            sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
            IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                2 * MAX(Activities.Estimated_Duration)
            )
        ) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @spQuery = N'               
        select  
            ' + @spSelectColumns + '  
        from   
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 1') + '  
        inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
        inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
        inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
        ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
            on Constants_Language.Disprz_Language_Code in (  
                iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
                iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
            )','') + '  
        ' + IIF(@orderBy = 'activityType' or @activityType is not null or @fetchType = 2,'left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id  
            and Document_Activity_Details.file_extn=''zip''  
            and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1','') + '  
        ' + IIF(@orderBy = 'provider' or @provider is not null or @fetchType = 2,'left join MOOC_PARTNERS on IIF(Modules.Module_Metadata = '''',0,cast(JSON_VALUE(Modules.Module_Metadata,''$.moduleCourseType'') as int)) = Partner_Id','') + '  
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
                select min(start_time) start_time, activity_id, user_id   
                from Learner_Activity_Analytics innerActAnalytics  
                where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
                group by activity_id, user_id   
            ) Activity_Audiences ','') + '  
  
        where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
        and Learner_Activity_Analytics.Meta_Data <> ''''
        and Modules.Module_Type=1  
        ' + iif(  
                @activityType is not null,   
                iif(  
                    @activityType = 100,   
                    ' and Document_Activity_Details.Activity_Id is not null '  
                    , ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)))   
            , '') + '  
        ' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '  
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Learner_Activity_Analytics.User_Id,  
            Activities.Activity_ID  
            ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
            ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
            ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Document_Activity_Details.Activity_Id','') + '  
            ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
            ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
            ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name','') + '  
            ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
            ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
            ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '              
        ' 
END  

IF isnull(@moduleType, 2) = 2 and @activityType is null and @provider is null
BEGIN
	SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'null as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'null as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English'' ' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @liveTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null as ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',null as ' + @activityStatusHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Module_Est_Time as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',Cumulative_Time_Spent timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(Cumulative_Time_Spent as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',
			cast(cast(Cumulative_Time_Spent as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
		'

		SET @liveQuery = N'
		select  
            ' + @spSelectColumns + '  
        from  
		' + IIF(@fetchType = 1,'Module_Audiences', '#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id ') + '
		INNER JOIN Modules ON Modules.Module_Id = Module_Audiences.Module_Id AND Modules.Module_Type = 2
		' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
		WHERE Module_Audiences.Is_Complete = 1
		AND Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '
		GROUP BY
		Module_Audiences.User_Id
		' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
		' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '
		' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
		' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Module_Name','') + '
		' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',Module_Type','') + '
		' + IIF(@orderBy = 'duration' or @fetchType = 2,',Module_Est_Time','') + '
		' + IIF(@orderBy = 'timeSpent' or @fetchType = 2,',Cumulative_Time_Spent','') + '
		' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Module_Audiences.Published_On','') + '
		' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Module_Audiences.Completed_On','') + '
		'
END
 
IF isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101 and @provider is null  
BEGIN  
    set @iltQuery = N'  
    select   
            ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
            ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
            ' + IIF(@fetchType = 1,'cast(Modules.Module_Id  as nvarchar(100))as Entity_Id,','') + '  
            ' + IIF(@fetchType = 1,'4 as Entity_Type','') + '  
  
			' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                                when Users.User_Status = 1 then  
                                                    ''Active''  
                                                when Users.User_Status = 2 then  
                                                    ''Inactive''  
                                                when Users.User_Status = 3 then  
                                                    ''Locked''  
                                                when Users.User_Status = 4 then  
                                                    ''Guest''  
                                                else ''Unknown''  
                                            end as  ' + @userStatusAlias,'') + '  
			' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
			' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  + '
            ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English'' ' + @languageHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',''' + @batchTerminology + ''' ' + @activityTypeHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Module_Batches.Batch_Name ' + @activityNameHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when ((Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0) OR Attendance_Status = ''present'')  
                then ''Completed''  
                when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)  
                then ''In Progress''  
                else  
                ''Not Started''  
                end as ' + @activityStatusHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'duration' or @fetchType = 2,',DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date) as ' + @durationHeaderAlias,'') + '  
            ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',
					CASE WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is null
							THEN cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2))
						  WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is not null
									THEN cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2)) + cast(SUM(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)) as decimal(18,2))
						  WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null
							THEN JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata,''$.sessionAttendedDuration'')
					END
			timeSpent','') + '  
			' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,', CAST(
					CASE WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is null
							THEN cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2))
						  WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is not null
									THEN cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2)) + cast(SUM(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)) as decimal(18,2))
						  WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null
							THEN JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata,''$.sessionAttendedDuration'')
					END AS nvarchar(150)) [Time Spent (mins)]','') + '   
            ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(#tblClassroomBatches.Enrolled_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,
					',CASE WHEN Module_Audiences.Completed_On IS NOT NULL
					THEN cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) 
					ELSE cast(SWITCHOFFSET(Module_Audiences.Updated_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) END ' + @completedOnHeaderAlias,'') + '  
            ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        FROM   
        ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 4') + '  
          
        INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID  
        INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID   
        INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = Module_Audiences.Module_ID AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id AND #tblClassroomBatches.User_Id = Module_Audiences.User_Id  
		LEFT JOIN Batch_Sessions ON Batch_Sessions.Module_Id = Modules.Module_ID AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id	
		LEFT JOIN Live_Session_To_Entity_Mappings ON Live_Session_To_Entity_Mappings.Entity_Id = Batch_Sessions.Module_SessionRecord_Id
		LEFT JOIN Live_Session_To_Entity_Module_Audiences ON Live_Session_To_Entity_Module_Audiences.Entity_Id = Batch_Sessions.Module_SessionRecord_Id AND Module_Audiences.User_Id = Live_Session_To_Entity_Module_Audiences.User_Id
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        WHERE Modules.Module_Type = 4  AND (Batch_Status = 3 OR Live_Session_To_Entity_Mappings.Entity_Id is null)
        AND Module_Audiences.Audience_Metadata IS NOT NULL and Module_Audiences.Audience_Metadata <> ''''  
        and (Module_Audiences.Is_Complete = 1 OR Attendance_Status = ''present'') 
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Modules.Module_Id,   
            Modules.Module_Name,   
            Module_Audiences.User_Id,   
            Module_Batches.Batch_Name,  
            Modules.Module_Est_Time,  
            Module_Audiences.Is_Complete,  
			#tblClassroomBatches.Attendance_status,
            Module_Audiences.Completion_Percentage,  
            #tblClassroomBatches.Enrolled_On,  
            Module_Audiences.Completed_On,
			Module_Audiences.Updated_On,
			Batch_Start_Date, Batch_End_Date,
			Live_Session_To_Entity_Mappings.Entity_Id,
			Batch_Sessions.Session_Start_Date,
			Live_Session_To_Entity_Module_Audiences.Audience_Metadata
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  
    '  
END  

if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100 and @provider is null
BEGIN  
     SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Learner_Activity_Analytics.Activity_Id  as nvarchar(100)) as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'40 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1 
					then ''Completed''
					else ''In Progress''
					end as ' + @activityStatusHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                            2 * MAX(Activities.Estimated_Duration)
                        )
					) / 60.0 as decimal(18,2)) timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
					sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
					2 * MAX(Activities.Estimated_Duration)  
				) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
					sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
					IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                        JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                        2 * MAX(Activities.Estimated_Duration)
                    )
				) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @iltPrePostQuery = N'  
              
        select  
            ' + @spSelectColumns + '  
        from   
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 40') + '  
        inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
        inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
        inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
        ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
            on Constants_Language.Disprz_Language_Code in (  
                iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
                iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
            )','') + '
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
                select min(start_time) start_time, activity_id, user_id   
                from Learner_Activity_Analytics innerActAnalytics  
                where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
                group by activity_id, user_id   
            ) Activity_Audiences ','') + '  
  
        where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
        and Modules.Module_Type=4  
        ' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)), '') + '   
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Learner_Activity_Analytics.User_Id,  
            Learner_Activity_Analytics.Activity_Id 
            ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
            ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
            '  + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
            ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
            ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
            ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
            ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
    '  
END   

if isnull(@moduleType, 3) = 3 and @activityType is null
BEGIN  
        SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Modules.Module_Id as nvarchar(100)) as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'3 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '		
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @moocTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
         ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)
					then ''Completed''
					when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)
					then ''In Progress''
					else
					''Not Started''
					end as ' + @activityStatusHeaderAlias,'') + '   
		 ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Modules.Module_Est_Time/60.0 as decimal(18,2)) ' + @durationHeaderAlias,'') + '  
		 ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @moocQuery = N'               
        select  
            ' + @spSelectColumns + '  
        from   
         ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 3') + ' 
			INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID 
			inner join MOOC_Course_Catalog on MOOC_Course_Catalog.MOOC_Course_ID = Modules.Module_LessonId
			inner join MOOC_PARTNERS on MOOC_PARTNERS.Partner_Id = MOOC_Course_Catalog.Partner_Id        
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
		' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
            on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        WHERE Modules.Module_Type = 3
        and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
		' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Modules.Module_Id,   
            Modules.Module_Name,   
            Module_Audiences.User_Id,   
		    Module_Audiences.Cumulative_Time_Spent,
            Modules.Module_Est_Time,  
            Module_Audiences.Is_Complete,  
            Module_Audiences.Completion_Percentage,  
            Module_Audiences.Published_On,  
            Module_Audiences.Completed_On,
			MOOC_PARTNERS.Partner_Name
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  			 
			' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  			
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '                    
        ' 
END  

if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1 and isnull(@provider, 60000) between 60000 and 69999
BEGIN 
	SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'Artifacts.Artifact_Id as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'5 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') + '
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English''' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Artifacts.Artifact_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @artifactTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',concat(Constants_Artifact_Providers.Provider_Name, '' - '', Constants_Artifact_Providers.Provider_Type)  ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
         ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Artifact_Audiences.Is_Complete = 1
					then ''Completed''
					else ''In Progress'' end as ' + @activityStatusHeaderAlias,'') + '   
		 ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Artifacts.Estimated_Duration_Seconds/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
		 ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Enrolled_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + ' 
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '   
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @artifactQuery = N'               
          select  
            ' + @spSelectColumns + '  
        from   
         ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics','#tblEntities INNER JOIN Learner_Artifact_Analytics
		  on  #tblEntities.User_Id = Learner_Artifact_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Artifact_Analytics.Artifact_Id and Entity_Type = 5') + ' 
				INNER JOIN Artifacts ON Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				INNER JOIN Artifact_Audiences on Artifact_Audiences.User_Id = Learner_Artifact_Analytics.User_Id and Artifact_Audiences.Artifact_Id = Learner_Artifact_Analytics.Artifact_Id
				INNER JOIN Constants_Artifact_Providers 
					on Artifacts.Artifact_Provider = Constants_Artifact_Providers.Provider_Code
					and Artifacts.Artifact_Provider_Type = Constants_Artifact_Providers.Provider_Type   
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Artifact_Analytics.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + ' 		
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  		
        WHERE  Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
		' + iif(@provider is not null, ' and Constants_Artifact_Providers.Provider_Id = ' + cast(@provider as varchar(100)), '') + '
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
           Artifacts.Artifact_Id, 
			Artifacts.Artifact_Name, 
			Learner_Artifact_Analytics.User_Id, 
			Artifacts.Estimated_Duration_Seconds,
			Artifact_Audiences.Is_Complete,
			Artifact_Audiences.Enrolled_On,
			Artifact_Audiences.Completed_On,
			Constants_Artifact_Providers.Provider_Type,
			Constants_Artifact_Providers.Provider_Name
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  		        
        ' 
END  

DECLARE @subQuery NVARCHAR(MAX)
SET @subQuery = ''  
IF @spQuery <> ''  
    SET @subQuery = @spQuery  

IF @liveQuery <> ''
BEGIN
	IF @subQuery <> ''
		SET @subQuery = @subQuery + ' UNION ALL ' + @liveQuery
	ELSE
		SET @subQuery = @liveQuery
END
  
IF @iltQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' + @iltQuery  
    ELSE  
        SET @subQuery = @iltQuery  
END  

IF @iltPrePostQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' +  @iltPrePostQuery 
    ELSE  
        SET @subQuery = @iltPrePostQuery  
END

IF @moocQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' +  @moocQuery 
    ELSE  
        SET @subQuery = @moocQuery  
END

IF @artifactQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' +  @artifactQuery 
    ELSE  
        SET @subQuery = @artifactQuery  
END

IF(@subQuery <> '')
BEGIN
	IF @fetchType = 1  
	BEGIN     
		SET @Query = N'  
		insert into #tblEntities  
		select DISTINCT TotalCount,User_Id,Entity_Id,Entity_Type from  
		(  
			select ' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount', 'null as TotalCount') + ',User_Id,Entity_Id,Entity_Type from  
			(  
			' + @subQuery + '  
			)a ' 
			+
		   iif(@isReport = 1,
				' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @enrolledOnHeaderAlias, @userNameAlias)+',Entity_Type,Entity_Id ','order by [' + @orderBy + '],Entity_Type,Entity_Id ') + ISNULL(@orderByType,'asc ') + '  
			' + IIF(@fetchType = 1,'OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS ','') + '  
			' + IIF(@fetchType = 1,'FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY','') + '  
		)a 	
		'  
	END  
	ELSE
	BEGIN
		SET @Query = @subQuery + iif(@isReport = 1,
				' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @enrolledOnHeaderAlias, @userNameAlias),'order by [' + @orderBy + '] ') + ISNULL(@orderByType,'asc ')   
	END  
END
ELSE IF(@fetchType = 2)
BEGIN  
	SET @Query = @dummySelectQuery
END
  
RETURN @Query  
  
END
GO

---- End of Script 17

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ======================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent summary analytics
-- ======================================================
CREATE OR ALTER PROCEDURE [dbo].[GetLearnerTimeSpentSummaryAnalytics]
(
    @udfFilterJson NVARCHAR(MAX),
    @offset INT,
    @fetchCount INT,
    @adminUserId INT,
    @firstName NVARCHAR(100),
    @lastName NVARCHAR(100),
    @userName NVARCHAR(150),
    @email NVARCHAR(150),
    @userStatus INT,
    @orderBy NVARCHAR(50),
    @orderByType NVARCHAR(50),
    @fromTimePeriod DATETIME,
    @toTimePeriod DATETIME,
    @searchText NVARCHAR(150),
    @isReport BIT,
	@includeTotalCount BIT,
	@userNameForEncryption NVARCHAR(150)=null,
    @emailForEncryption NVARCHAR(150)=null,
	@searchStringForEncryption NVARCHAR(150)=null,
    @outputColumnNames NVARCHAR(MAX) = '',
    @userIds NVARCHAR(MAX) = NULL
)
AS
BEGIN
    set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
    set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

    declare @totalCount bigint
    declare @udfSummaryColumn nvarchar(max);
    declare @udfSummaryColumnWithAlias nvarchar(max);
    declare @subAdminFilter nvarchar(max);
	SET @totalCount = 0;

    declare @whereQuery nvarchar(max)
    declare @query nvarchar(max);
    declare @userIdsFilterQuery nvarchar(max) 
	SET @whereQuery  = '';
	SET @userIdsFilterQuery  = '';
    declare @isGo1Available bit 
	SET @isGo1Available = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit)
    from Application_Settings
    where  Setting_Id = 33);
    declare @isArtifactAvailable bit 
	SET @isArtifactAvailable = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

    declare @moduleTerminology VARCHAR(300)
    declare @artifactTerminology VARCHAR(300)
    declare @spTerminology VARCHAR(300) 
    declare @iltTerminology VARCHAR(300) 
    declare @moocTerminology VARCHAR(300)
	declare @liveTerminology VARCHAR(300)
	
	 SET @moduleTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_module' and Language = 'en')
    SET @artifactTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_artefact' and Language = 'en')
    SET @spTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
    SET @iltTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_classroom_module' and Language = 'en')
    SET @moocTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_mooc_module' and Language = 'en')
	SET @liveTerminology = (select PluralForm
	from Terminology_View
	where ItemIdentifier = 'term_live_module' and Language = 'en')


    declare @artifactTimeSpentAlias VARCHAR(300) 
    declare @iltPrePostTimeSpentAlias VARCHAR(300)
    declare @physicalIltTimeSpentAlias VARCHAR(300)
	declare @virtualIltTimeSpentAlias VARCHAR(300)
	declare @liveTimeSpentAlias VARCHAR(300)
    declare @spTimeSpentAlias VARCHAR(300)
    declare @go1TimeSpentAlias VARCHAR(300)
    declare @moocTimeSpentAlias VARCHAR(300)
    declare @totalTimeSpentHeaderAlias VARCHAR(300)
    declare @userIdHeaderAlias VARCHAR(300)
    declare @userNameHeaderAlias VARCHAR(300)
    declare @emailHeaderAlias VARCHAR(300)
    declare @userStatusAlias VARCHAR(300)

	SET @artifactTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @artifactTerminology + ' (mins)]', 'timeSpentArtifacts')
	SET @iltPrePostTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' Materials (mins)]', 'timeSpentILTPrePostReads')
    SET @physicalIltTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' - Physical (mins)]', 'timeSpentPhysicalILT')
	SET @virtualIltTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' - Virtual (mins)]', 'timeSpentVirtualILT')
	SET @liveTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @liveTerminology + ' (mins)]', 'timeSpentLive')
    SET @spTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @spTerminology + ' (mins)]', 'timeSpentSP')
    SET @go1TimeSpentAlias  = iif(@isReport = 1, '[Time Spent On Go1 ' + @moduleTerminology + ' (mins)]', 'timeSpentGo1')
    SET @moocTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @moocTerminology + ' (mins)]', 'timeSpentMooc')
    SET @totalTimeSpentHeaderAlias  = iif(@isReport = 1, '[Total Time Spent (mins)]', 'totalTimeSpent')
    SET @userIdHeaderAlias  = iif(@isReport = 1, '[User ID]', 'userId')
    SET @userNameHeaderAlias  = iif(@isReport = 1, '[User Name]', 'userName')
    SET @emailHeaderAlias  = iif(@isReport = 1, '[Email]', 'email')
    SET @userStatusAlias  = iif(@isReport = 1, '[User Status]', 'userStatus')

    DECLARE @ColumnEncrytpionEnabled BIT
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

CREATE TABLE #tblTimeSpentQueries
(
    header nvarchar(200),
    column_name nvarchar(200),
    query nvarchar(max)
)

CREATE TABLE #tblSummaryReport
(
    User_Id int,
    Time_Spent_Artifact decimal(18, 2),
    Time_Spent_ILT_PrePostReads decimal(18, 2),
    Time_Spent_ILT_Physical decimal(18, 2),
	Time_Spent_ILT_Virtual decimal(18, 2),
	Time_Spent_Live decimal(18,2),
    Time_Spent_SP decimal(18, 2),
    Time_Spent_Go1 decimal(18, 2),
    Time_Spent_Mooc decimal(18, 2),
    Total_Time_Spent decimal(18, 2)
)

CREATE TABLE #tblFilterUserIds
(
    User_Id int
)

CREATE TABLE #tblPaginatedList
(
    User_Id int
)

CREATE TABLE #tblClassroomBatches
(
	Module_ID INT,
	User_Id INT,
	Batch_Id INT,
	Attendance_Status NVARCHAR(MAX),
	Enrolled_On DATETIME
)

CREATE TABLE #tblRevelantBatches
(
	Module_ID INT,
	Batch_Id INT
)

CREATE TABLE #tblBatchSessions
(
	Module_ID INT,
	Batch_Id INT,
	Entity_Id INT,
	Session_Start_Date DATETIME,
	Session_End_Date DATETIME
)

    -- default order by field
    SET  @orderBy = ISNULL(@orderBy,'userName')

    -- Sub Admin Filter
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
            (select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ')
    from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
        from Admin_User_Data_Access_Restrictions
        where Admin_user_id = @adminUserId
        group by admin_user_id, field_id
                  ) as tmp)
        , '');
    

-- udf filter
IF @udfFilterJson is not null
begin
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
                    (
                        select
            string_agg(
                                    case when fieldValue is null
                                             then
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' is null '
                                         else
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')'
                                        end,
                                    ' and '
                                )
        from OPENJSON(@udfFilterJson)
                                      WITH
                                          (
                                          fieldId   NVARCHAR(20)   '$.fieldId',
                                          fieldValue  NVARCHAR(300)  '$.fieldValue'
                                          )as udfFilter
                    )
                , '')
end

IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilterUserIds
	exec FilterUserIdsForEncryptedDB null,null,null,null,null,null,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,@userIds
	IF ISNULL(@userIdsFilterQuery,'') = ''
		set @userIdsFilterQuery = ' INNER JOIN #tblFilterUserIds AS fui ON fui.User_Id = Users.User_Id ';
END
ELSE
BEGIN
    -- first name filter
    if ISNULL(@firstName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''

    -- last name filter
    if ISNULL(@lastName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''

    -- user name filter
    if ISNULL(@userName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''

    -- email filter
    if ISNULL(@email, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''

	if ISNULL(@searchText, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
		(
			Users.First_Name like ''%' + @searchText + '%''
			or Users.Last_Name like ''%' + @searchText + '%''
			or Users.User_Name like ''%' + @searchText + '%''
			or Users.Email like ''%' + @searchText + '%''
		)
        '
END
    -- user status filter
    if ISNULL(@userStatus, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))
	
	set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' (Users.Is_Archived is null or Users.Is_Archived <> 1) '

    print(@whereQuery)

   

    IF isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1
BEGIN
        set @query = N'
            select @totalCount = count(1) 
            from Users
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + @userIdsFilterQuery
            + iif(@whereQuery <> '', ' where ', '') + @whereQuery;
exec sp_executesql @query, N'@totalCount bigint out', @totalCount out
END

set @query = N'
            insert into #tblPaginatedList (User_id) 
            select user_id from (
                select 
                    Users.User_Id, 
					Users.User_Name ' + @userIdHeaderAlias + ',
                    Users.Display_Name ' + @userNameHeaderAlias + ',
                    Users.Email ' + @emailHeaderAlias + ',                 
                    case
                        when Users.User_Status = 1 then
                            ''Active''
                        when Users.User_Status = 2 then
                            ''Inactive''
                        when Users.User_Status = 3 then
                            ''Locked''
                        when Users.User_Status = 4 then
                            ''Guest''
                        else ''Unknown''
                    end as ' + @userStatusAlias + '
                    ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
                from users 
                left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id 
                ' + @userIdsFilterQuery +
                + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                     ' ) tmp ' +
                     iif(@isReport = 1, ' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @userStatusAlias,' [User Name] '),
                         iif(@orderBy = @totalTimeSpentHeaderAlias, '', 'order by [' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), 'user_id', @orderBy) + '] ' + ISNULL(@orderByType,'asc ') + '
                  OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
                 FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                                 )
                             )
exec(@query)

DECLARE @includetblSummaryReport BIT
SET @includetblSummaryReport = 1
if isnull(@isReport, 0) <> 1 and @orderBy in (@artifactTimeSpentAlias,@iltPrePostTimeSpentAlias,@physicalIltTimeSpentAlias,@virtualIltTimeSpentAlias,@liveTimeSpentAlias,@spTimeSpentAlias,@go1TimeSpentAlias,@moocTimeSpentAlias)
begin
    SET @includetblSummaryReport = 0
end

    if @isArtifactAvailable = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @artifactTimeSpentAlias, 'Time_Spent_Artifact', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(
                        dbo.MinOfTwo(
                            sum(Learner_Artifact_Analytics.Time_Spent), 
                            1.5 * max(Artifacts.Estimated_Duration_Seconds)
                        ) / 60.0 
                    as decimal(18,2)) as timeSpent,
                    Learner_Artifact_Analytics.User_Id
                from Learner_Artifact_Analytics '
		+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Artifact_Analytics.User_Id = #tblSummaryReport.User_Id ','')+'
		' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Learner_Artifact_Analytics.User_Id', '') + '                
				inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
                where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                group by Artifacts.Artifact_Id, Learner_Artifact_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @iltPrePostTimeSpentAlias, 'Time_Spent_ILT_PrePostReads', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select 
                cast(
                    dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                            2 * MAX(Activities.Estimated_Duration)
                        )
                    ) / 60.0
                as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+'
		' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Learner_Activity_Analytics.User_Id', '') +
            ' inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type = 4 -- ILT
            group by Activities.Activity_Id, Learner_Activity_Analytics.User_Id
        ) tmp
        group by user_id
    ');

SET @query = N'INSERT INTO #tblRevelantBatches
Select
Module_Id,
Batch_Id
FROM Module_Batches
WHERE Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
AND Module_Batches.Batch_Start_Date <=  ''' + cast(@toTimePeriod as varchar(100)) + '''
'
EXEC(@query)

INSERT INTO #tblClassroomBatches
select ma.Module_Id, 
ma.User_Id, 
mb.Batch_Id, 
CASE  
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NULL OR JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') = '[]') AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.attendance') = 0 then 'present' 
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 0 
AND JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]' AND 
EXISTS 
( 
	select  
	attendance 
	from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) 
	with  
	( 
		attendance int '$.attendance' 
	) 
	where attendance = 0 
) 
THEN 'present' 
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 1  
AND JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]' AND 
( 
	0 
	= 
	ALL 
	( 
		select  
		attendance 
		from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) 
		with  
		( 
			attendance int '$.attendance' 
		) 
	) 
) 
THEN 'present' ELSE 'absent' end as Attendance_status,
ma.Published_On as EnrolledOn
from   
( 
	select  
	Module_ID, 
	User_Id,
	Published_On,
	( 
		select attendance,comments,sessionParticipationLog,participation.batchId  for json path,WITHOUT_ARRAY_WRAPPER 
	) as Participation_Log, 
	( 
		select audMeta.batchId  for json path,WITHOUT_ARRAY_WRAPPER 
	) as Audience_Metadata
	from module_audiences 
	cross apply 
	( 
		select JSON_VALUE(Participation_Log,'$.attendance') as attendance,JSON_VALUE(Participation_Log,'$.comments') as 		comments,JSON_Query(Participation_Log,'$.sessionParticipationLog') as sessionParticipationLog,JSON_VALUE(Participation_Log,'$.batchId') as batchId 
		union  
		select  
		attendance,comments,sessionParticipationLog,batchId 
		from OPENJSON(Participation_Log,'$.additionalParticipationLogs') 
		with 
		( 
			attendance int '$.attendance', 
			comments NVARCHAR(MAX) '$.comments', 
			sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,  
			batchId int '$.batchId' 
		) 
	)as participation 
	cross apply
	(
		select JSON_MODIFY(Audience_Metadata,'$.webhookResponse',SUBSTRING(JSON_VALUE(Audience_Metadata,'$.webhookResponse'),1,3))  as audienceMetaData
	) audienceMeta
	cross apply 
	( 
		select 
		JSON_VALUE(audienceMetaData,'$.enrollmentType') as enrollmentType,
		JSON_VALUE(audienceMetaData,'$.participantMode') as participantMode,
		JSON_VALUE(audienceMetaData,'$.batchId') as batchId,
		(
			select value from openjson(audienceMetaData) where [key] = 'webhookResponse'
		)  as webhookResponse 
		union  
		select  
		enrollmentType,participantMode,batchId,SUBSTRING(webhookResponse,1,3)
		from OPENJSON(audienceMetaData,'$.additionalBatches') 
		with 
		( 
			enrollmentType int '$.enrollmentType', 
			participantMode int '$.participantMode', 
			batchId int '$.batchId', 
			webhookResponse NVARCHAR(MAX) '$.webhookResponse' 
		) 
	)as audMeta 
	where module_id in (select Module_ID from modules where Module_Type = 4) and audMeta.batchId = participation.batchId 
) as ma  
INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = ma.User_Id
left join Module_Batches mb on CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.batchId') as int) = mb.batch_id
INNER JOIN #tblRevelantBatches on #tblRevelantBatches.Module_Id = ma.Module_Id and #tblRevelantBatches.Batch_Id = mb.Batch_Id
inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID

SET @query = N'INSERT INTO #tblBatchSessions
Select
#tblClassroomBatches.Module_Id,
Batch_Sessions.Batch_Id,
Live_Session_To_Entity_Mappings.Entity_Id,
Session_Start_Date,
Session_End_Date
FROM
#tblClassroomBatches
LEFT JOIN Batch_Sessions ON Batch_Sessions.Module_Id = #tblClassroomBatches.Module_ID AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id	
LEFT JOIN Live_Session_To_Entity_Mappings ON Live_Session_To_Entity_Mappings.Entity_Id = Batch_Sessions.Module_SessionRecord_Id
'

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @physicalIltTimeSpentAlias, 'Time_Spent_ILT_Physical', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select
				case when Session_Start_Date is null
					then cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2))
					else cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2)) + cast(SUM(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)) as decimal(18,2))
				end timeSpent,
                Module_Audiences.User_Id
            FROM Module_Audiences '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+'
		' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Module_Audiences.User_Id', '') +
            ' INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
            INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
            INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = Module_Audiences.Module_ID AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id AND #tblClassroomBatches.User_Id = Module_Audiences.User_Id  
			LEFT JOIN Batch_Sessions ON Batch_Sessions.Module_Id = Modules.Module_ID AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id	
			LEFT JOIN Live_Session_To_Entity_Mappings ON Live_Session_To_Entity_Mappings.Entity_Id = Batch_Sessions.Module_SessionRecord_Id
            WHERE Modules.Module_Type = 4 AND Live_Session_To_Entity_Mappings.Entity_Id is null
            AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
            and (Module_Audiences.Is_Complete = 1 OR Attendance_Status = ''present'')
            group by Modules.Module_Id, Module_Audiences.User_Id, Session_Start_Date
        ) as tmp
        group by user_id
    ');              


insert into #tblTimeSpentQueries
(header, column_name, query)
values( @virtualIltTimeSpentAlias, 'Time_Spent_ILT_Virtual', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select
				CAST(JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata,''$.sessionAttendedDuration'') AS DECIMAL(18,2)) timeSpent,
                Module_Audiences.User_Id
            FROM Module_Audiences '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+'
		' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Module_Audiences.User_Id', '') +
            ' INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
            INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
            INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = Module_Audiences.Module_ID AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id AND #tblClassroomBatches.User_Id = Module_Audiences.User_Id  
			INNER JOIN Batch_Sessions ON Batch_Sessions.Module_Id = Modules.Module_ID AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id	
			INNER JOIN Live_Session_To_Entity_Module_Audiences ON Live_Session_To_Entity_Module_Audiences.Entity_Id = Batch_Sessions.Module_SessionRecord_Id AND Module_Audiences.User_Id = Live_Session_To_Entity_Module_Audiences.User_Id
            WHERE Modules.Module_Type = 4 AND Batch_Status = 3
            AND Module_Audiences.Audience_Metadata IS NOT NULL and Module_Audiences.Audience_Metadata <> ''''
            and (Module_Audiences.Is_Complete = 1 OR Attendance_Status = ''present'')
        ) as tmp
        group by user_id
    ');

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @liveTimeSpentAlias, 'Time_Spent_Live', N'
		select user_id, sum(timeSpent) timeSpent
		from
		(
			select
			Cumulative_Time_Spent timeSpent,
			Module_Audiences.User_Id as user_id
			from
			Module_Audiences '
			+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+'
			' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Module_Audiences.User_Id', '') +
			' INNER JOIN Modules ON Modules.Module_Id = Module_Audiences.Module_Id
			and Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			and Module_Type = 2
		) as tmp
		group by user_id
');

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @spTimeSpentAlias, 'Time_Spent_SP', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select
                cast(dbo.MinOfTwo(
                    sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                    IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                        JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                        2 * MAX(Activities.Estimated_Duration)
                    )
                ) / 60.0 as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+'
		' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Learner_Activity_Analytics.User_Id', '') +
            ' inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
            left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type=1 -- SP
            and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
            group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
        ) as tmp
        group by user_id
    ')

    if @isGo1Available = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @go1TimeSpentAlias, 'Time_Spent_Go1', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                            2 * MAX(Activities.Estimated_Duration)
                        )
                    ) / 60.0 as decimal(18,2)) timeSpent,
                    Learner_Activity_Analytics.User_Id 
                from Learner_Activity_Analytics '
		+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+'
		' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Learner_Activity_Analytics.User_Id', '') +
                ' inner join Module_Activities_Mapping on Learner_Activity_Analytics.Activity_ID = Module_Activities_Mapping.Activity_Id
                inner join Activities ON Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
                inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
                inner join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                and Modules.Module_Type=1 -- SP
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
                group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values(@moocTimeSpentAlias, 'Time_Spent_Mooc', N'
        select
            cast(sum(
                case when Module_Audiences.Cumulative_Time_Spent > 0 then
                    dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
                else 
                    (Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
                end
            )
            as decimal(18,2)) timeSpent,
            Module_Audiences.User_Id
        from Module_Audiences '
	+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+'
	' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Module_Audiences.User_Id', '') +
        ' inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
        where Modules.Module_Type=3 -- MOOC
        and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
        group by Module_Audiences.User_Id
    ');

SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

    if (not exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy) and @orderBy != @totalTimeSpentHeaderAlias) or isnull(@isReport, 0) = 1
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select user_id from (
                select 
                    Users.User_Id, 
					Users.User_Name ' + @userIdHeaderAlias + ',
                    Users.Display_Name ' + @userNameHeaderAlias + ',
                    Users.Email ' + @emailHeaderAlias + ',                 
                    case
                        when Users.User_Status = 1 then
                            ''Active''
                        when Users.User_Status = 2 then
                            ''Inactive''
                        when Users.User_Status = 3 then
                            ''Locked''
                        when Users.User_Status = 4 then
                            ''Guest''
                        else ''Unknown''
                    end as ' + @userStatusAlias + '
                    ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
                from users 
                left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id 
                ' + @userIdsFilterQuery +
                + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                     ' ) tmp ' +
                     iif(@isReport = 1, ' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @userStatusAlias,' [User Name] '),
                         iif(@orderBy = @totalTimeSpentHeaderAlias, '', 'order by [' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), 'user_id', @orderBy) + '] ' + ISNULL(@orderByType,'asc ') + '
                  OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
                 FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                                 )
                             )
        exec(@query)
end

    if @orderBy = @totalTimeSpentHeaderAlias
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select users.user_id 
            from users 
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + @userIdsFilterQuery +
             + iif(@whereQuery <> '', ' where ', '') + @whereQuery
        exec(@query)
end

    if isnull(@isReport, 0) <> 1 and exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy)
begin
        set @query = N'
            insert into #tblSummaryReport (user_id, ' + (select column_name
        from #tblTimeSpentQueries
        where header = @orderBy) + ') 
            select users.user_id,  tmp.timeSpent
            from users 
            left join (
                ' + (select query
        from #tblTimeSpentQueries
        where header = @orderBy) + '
            ) tmp on tmp.user_id = users.user_id
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + @userIdsFilterQuery +
            + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                         'order by tmp.timeSpent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
        exec(@query)
end


    declare @timeSpentQuery nvarchar(max)
    declare @column nvarchar(200) 
	SET @column = (select column_name
    from #tblTimeSpentQueries
    where header = @orderBy)

    --loop through other columns and then update the column values
    declare query_cursor cursor for
select column_name, query
from #tblTimeSpentQueries
where header != @orderBy

    open query_cursor

    fetch next from query_cursor into @column, @timeSpentQuery

    while @@FETCH_STATUS = 0
begin
        set @query = N'
            update t1
                set t1.' + @column + ' = t2.timeSpent
            from #tblSummaryReport t1 
            inner join (
            ' + @timeSpentQuery + '
            ) as t2 on t1.user_id = t2.user_id'

        exec(@query)

        fetch next from query_cursor into @column, @timeSpentQuery
end

CLOSE query_cursor  
DEALLOCATE query_cursor

update #tblSummaryReport
set Total_Time_Spent = ISNULL(Time_Spent_Artifact, 0)
    + ISNULL(Time_Spent_Go1, 0)
    + ISNULL(Time_Spent_ILT_Physical, 0)
	+ ISNULL(Time_Spent_ILT_Virtual, 0)
    + ISNULL(Time_Spent_ILT_PrePostReads, 0)
	+ ISNULL(Time_Spent_Live, 0)
    + ISNULL(Time_Spent_Mooc, 0)
    + ISNULL(Time_Spent_SP, 0)

    set @query = N'
        select 
            ' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
            Users.User_Name ' + @userIdHeaderAlias + ',
            Users.Display_Name ' + @userNameHeaderAlias + ',
            Users.Email ' + @emailHeaderAlias + ',
            case
                when Users.User_Status = 1 then
                    ''Active''
                when Users.User_Status = 2 then
                    ''Inactive''
                when Users.User_Status = 3 then
                    ''Locked''
                when Users.User_Status = 4 then
                    ''Guest''
                else ''Unknown''
            end as ' + @userStatusAlias + ',
            ' + iif(@isArtifactAvailable = 1, '#tblSummaryReport.Time_Spent_Artifact ' + @artifactTimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_ILT_PrePostReads ' + @iltPrePostTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_ILT_Physical ' + @physicalIltTimeSpentAlias + ',
			#tblSummaryReport.Time_Spent_ILT_Virtual ' + @virtualIltTimeSpentAlias + ',
			#tblSummaryReport.Time_Spent_Live ' + @liveTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_SP ' + @spTimeSpentAlias + ',
             ' + iif(@isGo1Available = 1, '#tblSummaryReport.Time_Spent_Go1 ' + @go1TimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_Mooc ' + @moocTimeSpentAlias + ',
            #tblSummaryReport.Total_Time_Spent ' + @totalTimeSpentHeaderAlias + '
            ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
        from Users
        inner join #tblSummaryReport on #tblSummaryReport.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
        ' + @userIdsFilterQuery +
        + iif(@orderBy = @totalTimeSpentHeaderAlias,
              ' order by #tblSummaryReport.Total_Time_Spent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                     , iif(@isReport = 1, ' order by '+IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @spTimeSpentAlias  ,' [User Name] '), ''))

SET @query = IIF(ISNULL(@outputColumnNames, '') <> '' , ' select ' + @outputColumnNames +' from ('+ @query +') as U ', @query)
    exec(@query)
END
GO


---- End of Script 18

CREATE OR ALTER PROCEDURE Evaluations_GetAvgAndCountAggregatesForEntity
	@entityId INT,
	@runEntityId INT,
	@evaluationType INT
AS
BEGIN

DECLARE @syncedEntityId INT = 0;
IF(@evaluationType = 4)
	BEGIN
		SET @syncedEntityId =  (select top 1 Journey_Id from Learner_Journeys where Journey_Id = @entityId and Journey_MetaData is not null and Journey_MetaData <> '' and ISJSON(Journey_MetaData) > 0 and CAST(JSON_VALUE(Journey_MetaData,'$.syncedToEvaluations') AS BIT) = 1)
	END
ELSE
	BEGIN
	IF @runEntityId IS NULL
		BEGIN 
			SET @syncedEntityId = (select top 1 Module_ID from Modules where Module_ID = @entityId)
		END
	ELSE
		BEGIN 
			SET @syncedEntityId = (select top 1 Batch_Id from Module_Batches where Module_Id = @entityId and Batch_Id =  @runEntityId)
		END
	END

IF @runEntityId is null
BEGIN
	IF(@syncedEntityId > 0)		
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
		Group_Name as GroupName,
		Runs.Audience_Completed as AudienceCompleted
		from Evaluations 
		inner join Evaluation_Runs Runs on Evaluations.Evaluation_Id = Runs.Evaluation_Id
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

	IF(@syncedEntityId > 0)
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
		Group_Name as GroupName,
		Runs.Audience_Completed as AudienceCompleted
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


---- End of Script 19
