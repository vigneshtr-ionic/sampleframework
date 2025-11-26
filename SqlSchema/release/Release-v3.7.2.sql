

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
        qsv.Result as status,
        '+IIF(@quizQuestionsCount is null ,'qsv.QuestionCount',@quizQuestionsCount)+' as totalQuestionCount,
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
---- End of Script 1


CREATE OR ALTER PROCEDURE [dbo].[GetLearnerModuleAnalytics]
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
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0,
	@fetchCountByStatus BIT = 0,
	@primaryTags NVARCHAR(MAX) = null,
	@secondaryTags NVARCHAR(MAX) = null,
	@userIds NVARCHAR(MAX) = null,
	@datePeriodType INT = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null,
	@isMyPeopleReport BIT = 0,
	@fetchDistinctBatchUsersCount BIT = 0,
	@teamFilterIds nvarchar(MAX)= null,
	@isLearnerLevelReport BIT = 0

AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblUserBatches
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes
--DROP TABLE IF EXISTS #tblStatusCounts
--DROP TABLE IF EXISTS #tblModuleJourneyNames
--DROP TABLE IF EXISTS #tblModuleAssesmentCount


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) 
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) 
DECLARE @batchDetailsQuery NVARCHAR(MAX) 
DECLARE @OrderByQuery AS NVARCHAR(MAX) 
DECLARE @moduleAudienceFilter NVARCHAR(MAX) 
DECLARE @timeZone VARCHAR(50) 
DECLARE @fullDayHours DECIMAL
DECLARE @dateType NVARCHAR(30)
DECLARE @moduleDetails NVARCHAR(MAX) 
DECLARE @timeSpentDetails NVARCHAR(MAX)

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @isJourneyFlow BIT = 0
IF @journeyId is not null
BEGIN
	SET @isJourneyFlow = 1
END

SET @iltDetailsQuery  = ''
SET @iltActivityDetailsQuery  = ''
SET @batchDetailsQuery  = ''
SET @OrderByQuery   = ''
SET @moduleAudienceFilter  = ''
SET @timeZone  = (select Setting_Value from Application_Settings where Setting_Id = 13)
SET @fullDayHours  = 8;
SET @moduleDetails  = ''


SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)
DECLARE @displayTime BIT 
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @ModuleAttributes AS NVARCHAR(MAX)
DECLARE @applyDateFilterOn NVARCHAR(MAX) 
SET @applyDateFilterOn  = ''

DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX)
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT
DECLARE @displayProgramCategory BIT 
DECLARE @isClassroomModulesExists BIT;
SET @displayProgramCategory = 0
SET @isClassroomModulesExists = 0;

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasModuleTypeId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleTypeId','[' + @moduleTerminology + ' Type Id]') 
declare @aliasModuleAuthorId varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorId','[' + @moduleTerminology + ' Author Id]') 
declare @aliasModuleAuthorName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorName','[' + @moduleTerminology + ' Author Name]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration (mins)]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (mins)]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasProgramCategoryName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ProgramCategoryName','[' + @programTerminology + ' Category Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score Percentage]')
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
declare @aliasModuleDueDate varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleDueDate','[Due Date]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
declare @aliasVenuedetails varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'Venue','[Venue]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

CREATE TABLE #tblModuleAttributes
(
  Module_Id INT
)

CREATE TABLE #tblStatusCounts
(
	moduleId INT,
	totalUserCount INT,
	completedCount INT,
	inprogressCount INT,
	notStartedCount INT	
)

IF @isReport = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX)
SET @ModuleAttributeColumns = NULL
IF @isLearnerLevelReport = 0
BEGIN
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B
END

DECLARE @TableColumns NVARCHAR(MAX);
SET @TableColumns=NULL
SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> '' AND @isLearnerLevelReport = 0
	BEGIN
		SET @Query = 'INSERT INTO #tblModuleAttributes 
					SELECT  *
				 FROM 
				 (SELECT Module_Attribute_Values.Module_Id,
				 Module_Attribute_Definitions.Attribute_Name,
				 Module_Attribute_Values.Attribute_Value
				  FROM Module_Attribute_Definitions
				  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
				 ) as PivotData
				 PIVOT
				 (
					MIN(Attribute_Value)
					FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
				 ) AS PivotResult'
		EXEC(@Query)
	END
END

IF @fetchManagerDetails = 1 AND @isLearnerLevelReport = 0
BEGIN
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;

    SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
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
Result NVARCHAR(20)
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
Batch_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
Batch_Id INT,
TotalCount INT
)

IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END


if(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags

CREATE TABLE #tblModuleAssesmentCount
(
	Module_Id INT,
	Assesment_Count INT
)

IF EXISTS (Select 1 from Modules m JOIN #tblFilteredModuleIds on m.Module_ID = #tblFilteredModuleIds.Module_Id 
WHERE m.Module_Type = 4) AND ISNULL(@fetchIltDetails, 0) = 0
BEGIN
	SET @isClassroomModulesExists = 1;
END
	
CREATE TABLE #tblUserBatches
(
	User_Id INT,
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT
)

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 1)
BEGIN
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	WHERE mb.Batch_Status <> 1
END


IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 0)
BEGIN
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	WHERE mb.Batch_Status <> 1

	INSERT INTO #tblUserBatches
	SELECT
		#tblUserBatches.User_Id,
		#tblUserBatches.Module_Id,
		batchId,
		Batch_Status
	FROM #tblUserBatches
	JOIN Module_Audiences ON Module_Audiences.Module_ID = #tblUserBatches.Module_Id AND Module_Audiences.User_Id = #tblUserBatches.User_Id
	CROSS APPLY 
	OPENJSON(Audience_Metadata,'$.additionalBatches')
	WITH (
		batchId int '$.batchId'
	)
END

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Mandatory_Learning.Learning_Item_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Journey_Mandatory_Learning.Learning_Item_Type = 1
END 
ELSE IF @journeyId IS NOT NULL
BEGIN
	insert into #tblModuleJourneyNames
	SELECT 
	Journey_Mandatory_Learning.Learning_Item_Id,
	Journey_Name,
	JOURNEY_USERS.User_Id
	from Learner_Journeys
	INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
	INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
	INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
	where Learner_Journeys.Journey_Id = @journeyId and Journey_Mandatory_Learning.Learning_Item_Type = 1
END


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
	Modules.Module_ID,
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
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Primary_Tag],
	(
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Secondary_Tag]
	from Modules
	inner join #tblFilteredModuleIds on Modules.Module_ID = #tblFilteredModuleIds.Module_Id
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

DECLARE @ModuleAudiencesTable NVARCHAR(30) 
SET @ModuleAudiencesTable =  'Module_Audiences'

IF(@moduleId is null and @moduleIds is null)
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

SET @moduleDetails = N''+ IIF(@fetchIltDetails = 1, ' CASE WHEN Modules.Module_Type = 4 THEN Batch_Start_Date ELSE Completion_Due_Date end as ', '
Completion_Due_Date as ')+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',
'

SET @timeSpentDetails = N' case
							when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
							when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
							when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
							else null end as ' + @aliasEstimatedDuration + ',
						   case
							when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time))
							when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
							when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
							when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0))
							when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent)
							when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
							else null end as ' + @aliasTimeSpent + ','

--The case statements inside the @SelectColumns is causing field name fetch issue while splitting only with comma. So add an extra space (', ') for seperating columns and avoid adding extra space inside inner case statement. The logic for UTIL_SplitString(@SelectColumns,', ') has been changed to split based on extra space.
SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 1 OR @isLearnerLevelReport = 1 ,'', ' Users.User_Id as UserId, ') + '
' + IIF(@isLearnerLevelReport = 0 , ' User_Name as ' + @aliasUserName + ', ','') + '
' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' totalUserCount, completedCount, notStartedCount, inProgressCount, ','') + ' 
' + IIF(@isLearnerLevelReport = 0 ,' Display_Name as ' + @aliasUserDisplayName + ',  Email, ','') + '
' + IIF(@isLearnerLevelReport = 0 , 'case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', ','')
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' '
+IIF(ISNULL(@isReport,0) = 0, ' #tblFilteredModuleAndUserIds.Batch_Id as Batch_Id, ','') + ' '
+ IIF(@isClassroomModulesExists = 1 AND ISNULL(@fetchIltDetails, 0) = 0, 'Module_Name + CASE WHEN (Batch_Name is not null) then ''-'' + Batch_Name else '''' end', 'Module_Name') + ' as ' + @aliasModuleName + ', ' 
+ ' (Select TOP 1 User_Name from Users where User_Id = Module_Author) as ' + @aliasModuleAuthorId + ', '
+ ' (
		SELECT TOP 1 Display_Name from Users
		WHERE User_Id = Module_Author
	)  as ' + @aliasModuleAuthorName + ', ' 
+ IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  
+ IIF(@journeyId IS NULL AND @isLearnerLevelReport = 0,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_Start_Date
			ELSE NULL
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ISNULL(Started_On,Published_On)
			when (Is_Complete = 0 and Completion_Percentage = 0)
			then NULL
			else
			Started_On
		END
	end
) 
as '+ @aliasStartedOn + ',', IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',', '')) + '
' + IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 
' ' + @moduleDetails + '','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time)) 
 when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0))
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent) 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
 else null end as ' + @aliasTimeSpent + ', ','')
 +IIF(ISNULL(@fetchModuleSpecificDetails,0) = 0 AND ISNULL(@fetchActivityAnalytics,0) = 0  AND @isMyPeopleReport = 1,''+@timeSpentDetails +'','')
 + IIF(ISNULL(@isReport,0) = 0, ' Enrollment_Type as EnrollmentType, ','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ', ','')
+ IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, ' case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Last_Accessed_On,Completed_On) else Last_Accessed_On end as ' + @aliasLatestActivityOn + ', ','')
+IIF(@journeyId IS NULL,IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN ''Completed''
			ELSE ''Not Started''
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
) 
as ') + @aliasModuleStatus + ', ','')
 + IIF(@fetchCompletionDetails = 1,IIF(@fetchIltDetails = 1, '(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN 100
			ELSE 0
		END
	ELSE Completion_Percentage END) as ','Completion_Percentage as ')  + @aliasCompletionPercentage + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Module_LessonId as ModuleLessonId, ','') + 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' Batch_Start_Date ','
Published_On ') + ' ELSE Published_On END as ' + @aliasPublishedOn + ', ' + '
' + IIF(@fetchCompletionDetails = 1, 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_End_Date
			ELSE NULL END',' Completed_On') + ' ELSE Completed_On END as ' + @aliasCompletedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ', ','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ', '),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId, ','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Programs.Program_Id as ProgramId, ','') + '
' + IIF(@journeyId IS NULL,' Program_Name as ' + @aliasProgramName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',ISNULL(#tblModuleAssesmentCount.Assesment_Count,0) as ' + @aliasAssesmentCount + ''+IIF(@isLearnerLevelReport = 0,', ISNULL(PassCount,0) as ' + @aliasPassCount + '',' ')+', AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ', AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ', Attendance, Comments, PreRead as ' + @aliasPreRead + ', InclassMaterial as ' + @aliasInclassMaterial + 
', PostRead as ' + @aliasPostRead + ', Survey, Batch_Name as ' + @aliasBatchName 
+ ', Batch_Start_Date as ' + @aliasBatchStartDate + ', Batch_End_Date as ' + @aliasBatchEndDate + ', CostPerLearner as '+ @aliasCostPerLearner 
+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',', Instructors, InstructorIds as '+@aliasInstructorUserIds)
,'') + '
' + IIF(@fetchIltDetails = 1, +', Venue as ' + @aliasVenueDetails,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ', ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ', TotalSessions as ' + @aliasTotalSessions 
+ ', SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ', ' + @UdfSummaryColumnName,'') + '
' + IIF((@isReport = 1 AND @isLearnerLevelReport = 0 ) AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
' + IIF (@ManagerHeaderColumnName <> '', ',' + @ManagerHeaderColumnName , '') + '
' + IIF (@ManagerHeaderColumnUserName <> '', ',' + @ManagerHeaderColumnUserName , '') 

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
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) = 0, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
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

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	batchStatus,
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
	JSON_VALUE(Batch_MetaData,''$.costperlearner'') as CostPerLearner,
	Batch_End_Date,
	JSON_VALUE(Batch_MetaData,''$.venue'') as Venue '
	+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',
	'	,STRING_AGG(Display_Name,'','') as Instructors,
		STRING_AGG(CONVERT(NVARCHAR(max),User_Name),'','') as InstructorIds')
	+'
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Users.User_Id,
	Modules.Module_Id,
	case 
				when (Is_Complete = 1 and Completed_On is not null) then 
					''Completed''
				when (Is_Complete = 0 and (Completion_percentage > 0 or (Modules.Module_Type = 1 and Started_On is not null))) then 
					''In Progress''
				else
					''Not Started''
			end as [status],
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join Module_Audiences on Module_Audiences.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = Module_Audiences.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id';
DECLARE @statusCountQuery NVARCHAR(MAX) = @moduleDetailQuery + '
	 group by Modules.Module_id,Users.User_id,Module_Audiences.Is_Complete,Module_Audiences.Completed_On,Module_Audiences.Is_Complete,Modules.Module_Type,Started_On,Module_Audiences.Completion_Percentage'
DECLARE @countQuery NVARCHAR(MAX) = N'
		select 
			Module_id as moduleId,
			count(1) totalUserCount,
			sum(
				case 
				when status = ''Completed'' then
					1
				else 0
				end
			) CompletedCount,
			sum(
				case 
				when status = ''In Progress'' then
					1
				else 0
				end
			) InProgressCount,
			sum(
				case 
				when status = ''Not Started'' then
					1
				else 0
				end
			) NotStartedCount
		from (' + @statusCountQuery + ') as allAudience group by Module_id
	'
if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@countQuery)
END


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.Module_Id = #tblFilteredModuleIds.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id', '') + '
		' + @moduleAudienceFilter + '
		order by Updated_On,'+@ModuleAudiencesTable+'.User_Id
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END
ELSE
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
		' + (select TOP 1 REPLACE(Item,'Module_Audiences.',@ModuleAudiencesTable+'.') from UTIL_SplitString(@SelectColumns,', ') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
		FROM #tblFilteredUserIds
		INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
		'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
		INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
		LEFT OUTER join '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
		+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + 
		 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID
		LEFT JOIN #tblModuleAssesmentCount on '+@ModuleAudiencesTable+'.Module_ID = #tblModuleAssesmentCount.Module_ID
		'+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + '
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblUserBatches.Batch_Id', '') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId','SkillName'))
		BEGIN
			SET @Query = @Query + ' LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
				INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id'
		END
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and CHARINDEX('['+@orderBy+']',@UdfSummaryColumnName)>0)
		begin
			SET @Query = @Query + 		
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
				' + IIF(@ManagerHeaderColumnName is not null or @ManagerHeaderColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' '
		end
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
		begin
			SET @Query = @Query 
			+ case when @fetchAssesmentDetail = 1 then
		' 
		OUTER APPLY
		(
			select
			COUNT
			(
				DISTINCT
				(
					case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
				)
			) as AssesmentCount,
			COUNT
			(
				DISTINCT
				(
					case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
				)
			) as PassCount,
			'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	' case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
           	ELSE
           		AVG(UserScorePercentage) 
       		END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	',case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
           ELSE
            CASE 
                when     
                COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
                MAX(Result)
                else
                cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
       		END
        END'
	else
	',null'
	end
	+
	' as AssesmentResult
			from
			Module_Activities_Mapping 
			INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
			LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND '+@ModuleAudiencesTable+'.User_ID = #tblActivityScoresView.UserId
			where Module_Id = Modules.Module_Id
			group by Module_Id
		) activityDetail '
		else
		' '
		end
		end

		SET @Query = @Query + ' '+
		REPLACE(@iltDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@batchDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		REPLACE(@moduleAudienceFilter,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		IIF(@isClassroomModulesExists = 1, IIF(@moduleAudienceFilter <> '',' AND',' WHERE') + ' (Modules.Module_Type <> 4 OR (#tblUserBatches.User_Id IS NOT NULL)) ','') 
		+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, 
		 ' order by Users.Updated_On '  + ISNULL(@orderByType,'Asc') ,
		 ' order by '+' '
         + IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when (Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') 
		 + ISNULL(@orderByType,'Asc') + IIF(@orderBy IN ('AssesmentCount','PassCount','AverageScore','AssesmentResult'), ',Modules.Module_Id ','') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ','')  )
		+ ' OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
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
	inner join #tblFilteredUserIds on  ActivityScores_View.UserId = #tblFilteredUserIds.User_Id

	Insert Into #tblModuleAssesmentCount
	Select distinct
			tblIds.Module_Id,Count(1) over(Partition by tblIds.Module_Id)
			From #tblFilteredModuleIds tblIds
			Join Module_Activities_Mapping mam on mam.Module_ID = tblIds.Module_Id
			Join Activities a on a.Activity_ID = mam.Activity_ID 
			Where
			(a.Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(mam.Activity_Id) = 1
			or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
			group by JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId'),tblIds.Module_Id
			order by tblIds.Module_Id

END

EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT User_Id from #tblFilteredModuleAndUserIdsWithDuplicates
	RETURN
END

IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Last_Accessed_On','CAST(SWITCHOFFSET(Last_Accessed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completion_Due_Date','CAST(SWITCHOFFSET(Completion_Due_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
LEFT JOIN #tblStatusCounts on #tblFilteredModuleAndUserIds.Module_ID = #tblStatusCounts.moduleId
LEFT JOIN #tblModuleAssesmentCount on #tblModuleAssesmentCount.Module_Id = #tblFilteredModuleAndUserIds.Module_ID
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
ELSE 
'INNER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(ISNULL(@fetchIltDetails, 0) = 0, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerHeaderColumnName is not null or @ManagerHeaderColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' ' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	' case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
           	ELSE
           		AVG(UserScorePercentage) 
       		END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	',case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
           ELSE
            CASE 
                when     
                COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
                MAX(Result)
                else
                cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
       		END
        END'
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

IF (ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	set @OrderByQuery = 'order by Users.Updated_On ' + ISNULL(@orderByType,'Asc') 
END
ELSE
BEGIN
	set @OrderByQuery = ' order by '+' '
       + IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when(Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') + '
	'+ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ',' ')
END

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)


END

GO
---- End of Script 2

/****** Object:  StoredProcedure [dbo].[GetTeamDetails]    Script Date: 16-06-2023 18:31:33 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO
CREATE OR ALTER PROCEDURE [dbo].[GetTeamDetails]
@userId INT,
@teamId INT,
@offset INT,
@limit INT,
@searchText NVARCHAR (150)=NULL,
@memberStatus INT,
@orderBy NVARCHAR (150)=NULL,
@orderByType NVARCHAR (150)='ASC',
@searchTextEncrypted NVARCHAR (150)=NULL
AS
BEGIN
    --DROP TABLE IF EXISTS #tblAllowedUserIds;
    --DROP TABLE IF EXISTS #tblSearchUserIds;
    CREATE TABLE #tblAllowedUserIds
    (
        User_Id INT
    )
    
    CREATE TABLE #tblSearchUserIds
    (
        User_Id INT
    )


    INSERT INTO #tblAllowedUserIds
        SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@userId)
    
    DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(*) FROM #tblAllowedUserIds)

	DECLARE @Member_Status_Requested INT = 5
	
	IF @allowedUserIdsForAdminAccessCount > 0
	BEGIN
		INSERT INTO #tblAllowedUserIds
		SELECT @userId
	END

	DECLARE @udfSummaryColumnWithAlias AS NVARCHAR (MAX) = NULL;
	DECLARE @likeSearch NVARCHAR(150)= '%' + @searchText + '%'
	DECLARE @ColumnEncrytpionEnabled BIT
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

    IF @ColumnEncrytpionEnabled = 1 and @searchTextEncrypted is not null 
    BEGIN
        INSERT INTO #tblSearchUserIds
        EXEC FilterUserIdsForEncryptedDB null,null,null,null,null,null,null,null,null,null,null,null,null,null,@searchTextEncrypted,null
    END

    SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',', '') + columnName
    FROM (SELECT Field_Id,
            CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;

    DECLARE @countQuery NVARCHAR(MAX)=N'SELECT
        COUNT(M.Member_Id)
    FROM Team_Members M 
    JOIN Users U ON M.Member_Id = U.User_Id'
    +IIF(@allowedUserIdsForAdminAccessCount > 0,' JOIN #tblAllowedUserIds t ON t.User_Id = U.User_Id ',' ')+
    +IIF(@ColumnEncrytpionEnabled = 1 and @searchTextEncrypted is not null,' JOIN #tblSearchUserIds ts on ts.User_Id = U.User_Id ','')+
    'WHERE M.Team_Id = '+CAST(@teamId as NVARCHAR(10))+'' 
    +IIF(@ColumnEncrytpionEnabled = 0 and @searchText is not null,
    ' AND (
            (U.First_Name IS NOT NULL AND U.First_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''') 
            OR 
            (U.Last_Name IS NOT NULL AND U.Last_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
        )',''
    )+
    ' AND (('+CAST(@memberStatus as NVARCHAR(10))+' = 0 AND M.Member_Status <> 5)  OR '+CAST(@memberStatus as NVARCHAR(10))+' = M.Member_Status)'
	
	EXEC(@countQuery)

    DECLARE @teamDetailsQuery NVARCHAR(MAX)=N'SELECT
        M.Member_Id userId,U.User_Name userName,M.Member_Role memberRole,M.Member_Status memberStatus,
        U.Profile_Pic ProfilePic,U.Display_Name AS userFullName,
        ' + @udfSummaryColumnWithAlias + '
    FROM Team_Members M 
    JOIN Users U ON M.Member_Id = U.User_Id
	'+IIF(@ColumnEncrytpionEnabled = 1 and @searchTextEncrypted is not null,'JOIN #tblSearchUserIds ts on ts.User_Id = U.User_Id','')+'
    LEFT JOIN UDF_Summary on M.Member_Id = UDF_Summary.User_Id '
    +IIF(@allowedUserIdsForAdminAccessCount > 0,' JOIN #tblAllowedUserIds t ON t.User_Id = U.User_Id ',' ')+
    'WHERE M.Team_Id = '+CAST(@teamId as NVARCHAR(10))+'
    AND (('+CAST(@memberStatus as NVARCHAR(10))+' = 0 AND M.Member_Status <> 5) OR '+CAST(@memberStatus as NVARCHAR(10))+' = M.Member_Status)'
    +IIF(@ColumnEncrytpionEnabled = 0 and @searchText is not null,
    ' AND (
            (U.First_Name IS NOT NULL AND U.First_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''') 
            OR 
            (U.Last_Name IS NOT NULL AND U.Last_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
        )',''
    )+
    'ORDER BY ' + IIF (@columnEncrytpionEnabled = 1, ' u.Updated_On', ISNULL(@orderBy,' u.Display_Name')) +'
    '+ ISNULL(@orderByType, 'ASC')+'
    OFFSET '+CAST(@offset as NVARCHAR(10))+' ROWS FETCH NEXT '+CAST(@limit as NVARCHAR(10))+' ROWS ONLY'    

	EXEC(@teamDetailsQuery)
	
END
GO


---- End of Script 3


CREATE OR ALTER PROCEDURE [dbo].[GetTeamsForUser]

    @userId INT,
    @teamStatus NVARCHAR (100),
	@offset INT,
	@fetchCount INT,  
	@searchText NVARCHAR(MAX),
    @fetchContentAssignmentTeams BIT
AS
BEGIN
	DECLARE 
        @canFilterByMyTeam BIT = 0,
        @canFilterByOtherTeam BIT = 0,
        @canFilterByPendingCount BIT = 0,
		@Member_Status_Invited INT = 1,
		@Member_Status_Enrolled INT = 2,
		@Member_Status_Rejected INT = 3,
		@Member_Status_Unenrolled INT = 4,
		@Member_Status_Requested INT = 5
		
    --  DROP TABLE IF EXISTS #tblTeamStatus
	--  DROP TABLE IF EXISTS #tblAllowedUserIds
	--  DROP TABLE IF EXISTS #enrolledTeamMembersCount

    CREATE TABLE #tblTeamStatus
    (
        teamStatus INT
    );

	CREATE TABLE #enrolledTeamMembersCount
	(
		enrolledCount INT,
		teamId INT
	);

    CREATE TABLE #tblAllowedUserIds
    (
        User_Id INT
    );

    INSERT INTO #tblAllowedUserIds
        SELECT 
            User_Id 
        FROM dbo.GetAllowedUserIdsForAdminAccess(@userId)

	DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(*) FROM #tblAllowedUserIds)
	
	IF @allowedUserIdsForAdminAccessCount > 0
        INSERT INTO #tblAllowedUserIds SELECT @userId
		
	DECLARE @likeSearch NVARCHAR(150)= '%' + @searchText + '%'

		
	DECLARE @enrolledQuery NVARCHAR(MAX) = N'SELECT 
												COUNT(Tm.Team_Id),Tm.Team_id
											 FROM Team_Members Tm '
											 +IIF(@allowedUserIdsForAdminAccessCount > 0,'JOIN #tblAllowedUserIds t ON t.User_Id = Tm.Member_Id ',' ')+
											 'WHERE Tm.Member_Status=' + cast(@Member_Status_Enrolled as varchar(10))+ '
											  GROUP By Tm.Team_Id'

	INSERT INTO #enrolledTeamMembersCount
		EXEC(@enrolledQuery)

    INSERT INTO #tblTeamStatus
        SELECT value FROM OPENJSON(@teamStatus)
	
    SET @canFilterByMyTeam = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 1) THEN 1 ELSE 0 END)
    SET @canFilterByOtherTeam = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 2) THEN 1 ELSE 0 END)
    SET @canFilterByPendingCount = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 3) THEN 1 ELSE 0 END)
    
    DECLARE @Query NVARCHAR(MAX)=N'SELECT
	(
		(SELECT 
			COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND ' + cast(@canFilterByMyTeam as varchar(10))+ ' = 1
		AND (T.Team_Name like '''+CAST(@likeSearch as NVARCHAR(150))+''')
		AND  ((T.Created_By = ' + cast(@userId as varchar(10))+ '  OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = ' + cast(@userId as varchar(10))+ ' AND Member_Status =' + cast(@Member_Status_Enrolled as varchar(10))+ ' AND ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0)))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))'
		+
        IIF((@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0)) ,
        '+(SELECT 
			COUNT(Team_Id)  
		FROM Teams T 
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND ' + cast(@canFilterByOtherTeam as varchar(10))+ ' = 1
		AND (T.Team_Name like '''+CAST(@likeSearch as NVARCHAR(150))+''')
		AND  ( T.Team_Type = 1 AND T.Created_By <> ' + cast(@userId as varchar(10))+ ' AND ((( ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = ' + cast(@userId as varchar(10))+ ' AND(Member_Status = ' + cast(@Member_Status_Enrolled as varchar(10))+ ' OR Member_Status = ' + cast(@Member_Status_Rejected as varchar(10))+ ')))) OR ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))'
        ,
		'')
		+
		IIF((@canFilterByMyTeam = 0 AND @canFilterByPendingCount = 1),
		'+(SELECT 
	        COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( (T.Created_By = ' + cast(@userId as varchar(10))+ ' AND EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = ' + cast(@Member_Status_Requested as varchar(10))+ ')))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))',
		'')
		+
	')'

	EXEC(@Query)

    SELECT 
        COUNT(Team_Id)  
    FROM Teams T  
    WHERE T.Is_Disabled = 0  
    AND ISJSON(T.Team_Metadata) =1
	AND  ((T.Created_By = @userId OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND Member_Status =@Member_Status_Enrolled AND @fetchContentAssignmentTeams = 0)))
	AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	
	IF (@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0))
	BEGIN
		SELECT 
			COUNT(Team_Id)  
		FROM Teams T 
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( T.Team_Type = 1 AND T.Created_By <> @userId AND (@fetchContentAssignmentTeams = 1 OR (@fetchContentAssignmentTeams = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND(Member_Status = @Member_Status_Enrolled OR Member_Status = @Member_Status_Rejected)))))
		AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	END
	ELSE
	BEGIN
		SELECT 0
	END
  	
	IF (@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0))
	BEGIN
		SELECT 
	        COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( (T.Created_By = @userId AND EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested)))
		AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	END
	ELSE
	BEGIN
		SELECT 0
	END
  	
    SELECT
        T.Team_Id teamId,T.Team_Type teamType,T.Team_Name teamName,
        T.Team_Description teamDescription,T.Team_Image_URL teamImageUrl,
        T.Created_By teamCreatedBy,T.Is_Disabled isDisabled, T.Team_Metadata teamMetadata ,
        ISNULL(tc.enrolledCount, 0) enrolledTeamMemberCount ,
        (CASE WHEN T.Created_By = @userId THEN (SELECT COUNT(1) FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested) ELSE 0 END) membershipApprovalPendingRequestCount 
    FROM Teams T
	LEFT JOIN #enrolledTeamMembersCount tc ON tc.teamId = T.team_Id
    WHERE
    T.Is_Disabled = 0
    AND (@searchText is null OR T.Team_Name like '%'+@searchText+'%')
	AND ISJSON(T.Team_Metadata) =1
	AND 1 = (CASE 
                WHEN @canFilterByMyTeam = 1
                    AND (T.Created_By = @userId OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND Member_Status = @Member_Status_Enrolled AND @fetchContentAssignmentTeams = 0)) 
                    AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1 
                WHEN @canFilterByOtherTeam = 1 
				     AND ((@allowedUserIdsForAdminAccessCount = 0 OR @fetchContentAssignmentTeams = 0))
                     AND  ( T.Team_Type = 1 AND T.Created_By <> @userId AND (@fetchContentAssignmentTeams = 1 OR (@fetchContentAssignmentTeams = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND(Member_Status = @Member_Status_Enrolled OR Member_Status = @Member_Status_Rejected)))))
					 AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1
                WHEN @canFilterByPendingCount = 1 
				     AND ((@allowedUserIdsForAdminAccessCount = 0 OR @fetchContentAssignmentTeams = 0))
                     AND ( (T.Created_By = @userId AND EXISTS (SELECT TM.Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested))) 
                     AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1
                ELSE 0
            END)
    ORDER BY T.Team_name DESC
    OFFSET @offset ROWS FETCH NEXT ISNULL(@fetchCount,20000) ROWS ONLY
END

GO
---- End of Script 4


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
	@sessionName NVARCHAR (1000)=NULL,
	@timezoneOffsetInMins INT = NULL 	
AS

BEGIN  
   DROP TABLE IF EXISTS #userPermissions,#tblFilteredBatches,#audienceBatchIds,#moduleBatches,#moduleAudiencesParticipationLogDetail,#classroomModuleUsers  
     
	IF(@moduleId = 0)
   BEGIN
    SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1  
   END
   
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
    IIF (@startDate IS NOT NULL AND @startDate <> '' AND @moduleId <> 0, ' batchStartDate >=''' + CAST (CAST(SWITCHOFFSET(@startDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + ''' AND ', '') +   
    IIF (@startDate IS NOT NULL AND @startDate <> '' AND @moduleId = 0, ' CAST(SWITCHOFFSET(batchStartDate,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) <=''' + CAST(CAST(@startDate AS DATE) AS VARCHAR (100)) + ''' AND ', '') +   
    IIF (@endDate IS NOT NULL AND @endDate <> ''  AND @moduleId <> 0, ' batchEndDate <=''' + CAST (CAST(SWITCHOFFSET(@endDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + '''  AND ', '') +   
    IIF (@endDate IS NOT NULL AND @endDate <> ''  AND @moduleId = 0, ' CAST(SWITCHOFFSET(batchEndDate,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) >=''' + CAST (CAST(@endDate AS DATE) AS VARCHAR (100))  + '''  AND ', '') +   
    IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name = ''' + @sessionName + '''  AND ', '') +   
    IIF (@authorNameEncrypted IS NOT NULL AND @authorNameEncrypted <> '', ' bau.[Display_Name] = ''' + @authorNameEncrypted + '''  AND ', '')+  
	IIF (@moduleId = 0 ,'CAST(JSON_VALUE(Batch_MetaData,''$.isNominationBatch'') as BIT) = 0  AND ','');
  END  
  ELSE  
  BEGIN  
  SET @batchFilterQuery =   
    IIF (@batchName IS NOT NULL  AND @batchName <> '', ' batchName LIKE ''%' + @batchName + '%'' AND ', '') +   
    IIF (@userName IS NOT NULL  AND @userName <> '', '((mau.User_Name LIKE ''%' + @userName + '%'' OR mau.First_Name LIKE ''%' + @userName + '%'' OR mau.Last_Name LIKE ''%' + @userName + '%'') OR (bau.User_Name LIKE ''%' + @userName + '%'' OR bau.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'') OR (miu.User_Name LIKE ''%' + @userName + '%'' OR miu.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%''))  AND ', '') +   
    IIF (@email IS NOT NULL  AND @email <> '', ' (mau.Email LIKE ''%' + @email + '%'' OR bau.Email LIKE ''%' + @email + '%'' OR miu.Email LIKE ''%' + @email + '%'')  AND ', '') +   
    IIF (@status IS NOT NULL AND @status <> '', ' batchStatus IN (' + CAST (@status AS NVARCHAR (10)) + ')  AND ', '') +   
    IIF (@startDate IS NOT NULL  AND @startDate <> '' AND @moduleId <> 0, ' batchStartDate >=''' + CAST (CAST(SWITCHOFFSET(@startDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + ''' AND ', '') +   
    IIF (@startDate IS NOT NULL AND @startDate <> '' AND @moduleId = 0, ' CAST(SWITCHOFFSET(batchStartDate,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) <=''' + CAST(CAST(@startDate AS DATE) AS VARCHAR (100))  + ''' AND ', '') +  
 
    IIF (@endDate IS NOT NULL AND @endDate <> '' AND @moduleId <> 0, ' batchEndDate <=''' + CAST (CAST(SWITCHOFFSET(@endDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + '''  AND ', '') +   
    IIF (@endDate IS NOT NULL AND @endDate <> ''  AND @moduleId = 0, ' CAST(SWITCHOFFSET(batchEndDate,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) >=''' + CAST (CAST(@endDate AS DATE)AS VARCHAR (100)) + '''  AND ', '') +   
    IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name LIKE ''%' + @sessionName + '%''  AND ', '') +   
    IIF (@authorName IS NOT NULL AND @authorName <> '', 'bau.User_Name LIKE ''%'+ @authorName +'%'' OR bau.First_Name LIKE ''%' + @authorName + '%'' OR bau.Last_Name LIKE ''%' + @authorName + '%'' OR bau.[Display_Name] LIKE ''%' + @authorName + '%''  AND ', '') +
	IIF (@moduleId = 0 ,'CAST(JSON_VALUE(batchMetaData,''$.isNominationBatch'') as BIT) = 0  AND ','');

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
    WHERE  ([module].Module_Id = @moduleId OR @moduleId = 0)  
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
  
 IF(@moduleId = 0)  
 BEGIN  
  SET @isBatchCreator = 1  
  SET @isOnlyInstructor = 1  
 END  
  
      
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
    WHERE  (Module_ID = @moduleId OR @moduleId = 0)  
  
    UNION ALL  
  
    SELECT Instructor_User_Id,Batch_Id from Module_Batch_Instructors WHERE ( Module_Id = @moduleId OR @moduleId = 0)  
  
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
    WHERE  (Module_Id = @moduleId OR @moduleId = 0)  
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
  
  
    IF(@moduleId <> 0)  
 BEGIN  
  SELECT COUNT([batch].[Batch_Id])  
    FROM   Module_Batches AS [batch]  
    WHERE  ( Module_Id = @moduleId)  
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
 END  
 ELSE  
 BEGIN  
   DECLARE @QueryCount AS NVARCHAR (MAX) = NULL;  
     SET @QueryCount =' SELECT  Count(distinct mb.batchId) from #moduleBatches mb
						 INNER JOIN Users bau On bau.User_Id =  mb.batchAuthorId  
						 LEFT JOIN Batch_Sessions BS on BS.Batch_id = mb.batchId'
						 + ISNULL(@requiredJoinsQuery, '') + ' ' + ISNULL(@batchFilterQuery, '') + ''  
						 +IIF(@requiredJoinsQuery is not null OR @batchFilterQuery is not null,' AND ', ' WHERE ' )
						 +'(CAST(SWITCHOFFSET(Session_Start_Date,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) <= '''+CAST(CAST(@startDate AS DATE) as nvarchar(max))+''' AND CAST(SWITCHOFFSET(Session_End_Date ,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) >= '''+CAST(CAST(@endDate AS DATE) as nvarchar(max))+''''
						 +'  OR (BS.Module_SessionRecord_Id is null)) '
  EXECUTE (@QueryCount);  
 END  
  
    DECLARE @Query AS NVARCHAR (MAX) = NULL;  
    SET @Query = 'INSERT INTO #tblFilteredBatches  
    SELECT distinct mb.* from #moduleBatches mb  
 INNER JOIN Users bau On bau.User_Id =  mb.batchAuthorId  
 ' + ISNULL(@requiredJoinsQuery, '') + ' ' + ISNULL(@batchFilterQuery, '') + '  
 ORDER BY ' + @orderBy + ' ' + @orderByType + '  
 OFFSET ' + CAST (@offset AS NVARCHAR (100)) + ' ROWS FETCH NEXT ' + CAST (@limit AS NVARCHAR (100)) + ' ROWS ONLY';  
    EXECUTE (@Query);  
  
  
      IF(@moduleId <> 0)
  BEGIN
	SELECT #tblFilteredBatches.*,  
	 Users.Display_Name AS batchAuthorName,  
     M.Module_Name as moduleName,  
     S.Skill_ID as skillId,  
     S.Skill_Name as skillName,  
     P.Program_Id as programId,  
     P.Program_Name as programName  
    FROM   #tblFilteredBatches  
           INNER JOIN  
           USERS  
           ON Users.User_Id = batchAuthorId  
     JOIN Modules M on M.Module_ID = #tblFilteredBatches.moduleId  
     JOIN Skills S on S.Skill_ID = M.Skill_ID  
     JOIN Programs P on P.Program_Id = S.Program_Id;  
  END
  ELSE
   BEGIN
		SELECT #tblFilteredBatches.*,  
		 Users.Display_Name AS batchAuthorName,  
		 M.Module_Name as moduleName,  
		 S.Skill_ID as skillId,  
		 S.Skill_Name as skillName,  
		 P.Program_Id as programId,  
		 P.Program_Name as programName  
		FROM   #tblFilteredBatches  
			   INNER JOIN  
			   USERS  
			   ON Users.User_Id = batchAuthorId  
		 JOIN Modules M on M.Module_ID = #tblFilteredBatches.moduleId  
		 JOIN Skills S on S.Skill_ID = M.Skill_ID  
		 JOIN Programs P on P.Program_Id = S.Program_Id
		 LEFT JOIN Batch_Sessions BS on BS.Batch_id = #tblFilteredBatches.batchId
		 WHERE
			(@moduleId = 0 AND CAST(SWITCHOFFSET(Session_Start_Date,ISNULL(@timezoneOffsetInMins,330)) AS DATE) <= CAST(@startDate AS DATE) AND CAST(SWITCHOFFSET(Session_End_Date , ISNULL(@timezoneOffsetInMins,330)) AS DATE) >= CAST(@endDate AS DATE))
			OR (BS.Module_SessionRecord_Id is null)
		GROUP BY #tblFilteredBatches.batchId,#tblFilteredBatches.moduleId,#tblFilteredBatches.batchAuthorId,#tblFilteredBatches.batchEndDate,#tblFilteredBatches.batchMetaData,#tblFilteredBatches.batchStartDate,#tblFilteredBatches.batchName,#tblFilteredBatches.batchStatus, 
		Users.Display_Name,M.Module_Name,S.Skill_ID,S.Skill_Name,P.Program_Id,P.Program_Name;
	END 

	 SELECT  Batch_id AS batchId,COUNT(Module_SessionRecord_Id) as sessionCount FROM   Batch_Sessions  
           INNER JOIN  
           #tblFilteredBatches AS mb  
           ON mb.moduleId = Module_Id AND mb.batchId = Batch_id  
		WHERE   
		(@moduleId = 0 AND CAST(SWITCHOFFSET(Session_Start_Date,ISNULL(@timezoneOffsetInMins,330)) AS DATE) <= CAST(@startDate AS DATE) AND CAST(SWITCHOFFSET(Session_End_Date , ISNULL(@timezoneOffsetInMins,330)) AS DATE) >= CAST(@endDate AS DATE)) OR  
		(@moduleId <> 0)
		GROUP BY Batch_id
		;  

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
   SELECT participantMode, batchId                                             FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta  
           INNER JOIN  
           #tblFilteredBatches AS moduleBatch  
           ON audMeta.batchId = moduleBatch.batchId  
    WHERE  (module_audiences.Module_ID = @moduleId OR @moduleId = 0)  
           AND audMeta.batchId = participation.batchId and ISJSON(Audience_Metadata) = 1;  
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
   AND (0 = ALL (SELECT attendance FROM   OPENJSON (JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.sessionParticipationLog')) WITH (attendance INT '$.attendance'))) THEN 'present' ELSE 'absent' END AS Attendance_status,  
           mb.Batch_Status AS batchStatus  
    INTO   #classroomModuleUsers  
    FROM   #moduleAudiencesParticipationLogDetail AS ma  
           LEFT OUTER JOIN  
           Module_Batches AS mb  
           ON CAST (JSON_VALUE(ISNULL(NULLIF (ma.Participation_Log, ''), '{}'), '$.batchId') AS INT) = mb.batch_id  
    WHERE  ( ma.Module_ID = @moduleId OR @moduleId = 0)  
    SELECT *  
    FROM   #classroomModuleUsers;  
    SELECT invite.*  
    FROM   Module_Nomination_Invitees AS invite  
           INNER JOIN  
           #tblFilteredBatches AS mb  
           ON mb.moduleId = invite.Module_Id  
     AND mb.batchId = invite.batch_id  
           LEFT OUTER JOIN  
           #classroomModuleUsers AS clUsers  
        ON invite.Module_Id = clUsers.Module_Id  
              AND invite.Batch_Id = clUsers.Batch_Id  
              AND invite.User_Id = clUsers.User_Id  
    WHERE  ( invite.Module_ID = @moduleId OR @moduleId = 0);  
  
 SELECT  
 Batch_Id AS batchId,  
 Instructor_User_Id AS UserId,  
 Instructor_User_Id AS instructorId,
 U.Email AS email,  
 U.User_Name AS UserName,  
 U.Display_Name AS instructorName  
 FROM Module_Batch_Instructors MBI  
 INNER JOIN  
           #tblFilteredBatches AS mb  
           ON mb.moduleId = MBI.Module_Id  
     AND mb.batchId = MBI.Batch_Id   
 JOIN Users U ON MBI.Instructor_User_Id = U.User_Id  
 WHERE  ( MBI.Module_ID = @moduleId OR @moduleId = 0);  
  
 SELECT FA.Attachment_Context_Id AS attachmentContextId,  
 FA.Attachment_Context_Type AS attachmentContextType,  
 FA.Attachment_Id AS attachmentId,  
 FA.Orginal_File_Url AS fileUrl  
 from File_Attachments FA  
 INNER JOIN #tblFilteredBatches ON FA.Attachment_Context_Id = #tblFilteredBatches.batchId  
 AND FA.Attachment_Context_Type = 7 -- Batch attachment  
  
END  
GO
---- End of Script 5


/****** Object:  StoredProcedure [dbo].[GetInvalidUsersWithReasonInILTBatch]    Script Date: 31/1/2023 11:10:20 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetInvalidUsersWithReasonInILTBatch]
(
	@userNames NVARCHAR(MAX),
	@adminUserId INT = 0,
	@emails NVARCHAR(MAX),
	@batchId INT = 0,
	@moduleId INT = 0,
	@userIds NVARCHAR(MAX)
)
AS
BEGIN

DECLARE @ColumnEncrytpionEnabled BIT

SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from dbo.GetAllowedUserIdsForAdminAccess(@adminUserId));

DECLARE @userNameColumn NVARCHAR(100) = IIF(@ColumnEncrytpionEnabled = 1,'U.User_Name','tud.userName')
DECLARE @userEmailColumn NVARCHAR(100) = IIF(@ColumnEncrytpionEnabled = 1,'U.Email','tud.email')

DECLARE @Invalid_User INT = 1,
		@Deactivated_User INT = 2,
		@User_Already_Present_In_The_Batch INT = 3,
		@No_Access INT = 4,
		@Restricted_User INT = 5

-- DROP TABLE IF EXISTS #tblUserDetails
-- DROP TABLE IF EXISTS #tblUserIds

CREATE TABLE #tblUserDetails
(
  userName NVARCHAR(150),
  email NVARCHAR(150)
)

CREATE TABLE #tblUserIds
(
	userId INT
)

IF @ColumnEncrytpionEnabled =1 
BEGIN
	INSERT INTO #tblUserIds
		SELECT value FROM OPENJSON (@userIds)
END
ELSE
BEGIN
	INSERT INTO #tblUserDetails(userName,email)
		SELECT value,NULL FROM OPENJSON (@userNames)
		WHERE value !='';
	INSERT INTO #tblUserDetails
		SELECT NULL,value FROM OPENJSON (@emails)
		WHERE value!='';
END

DECLARE @query NVARCHAR(MAX)= N'SELECT 
		'+ @userNameColumn +' AS userName,
		'+ @userEmailColumn +' AS email,
		U.Display_Name AS userFullName,
		R.ReasonCode AS reasonCode
	FROM Users U
	'+IIF(@ColumnEncrytpionEnabled = 0,
	'RIGHT JOIN #tblUserDetails tud ON tud.userName = U.User_Name or tud.email = U.Email',
	'INNER JOIN #tblUserIds tui ON tui.userId = U.User_Id')+'
	LEFT JOIN Module_Audiences ma on ma.Module_id= '+ CAST(@moduleId AS NVARCHAR(20)) +' AND ma.User_Id = U.User_Id
	OUTER APPLY 
	(
	SELECT
		CASE
			WHEN U.User_Id IS NULL THEN '+CAST(@Invalid_User AS NVARCHAR(10))+'
			WHEN U.User_Status = '+CAST(@Deactivated_User AS NVARCHAR(10))+' THEN '+CAST(@Deactivated_User AS NVARCHAR(10))+'  
			WHEN '+CAST(@batchId AS NVARCHAR(20))+' IN (
				select JSON_VALUE(ma.Audience_Metadata,''$.batchId'') as batchId
				union all
				select 
					r.batchId as batchId
				from OPENJSON(ma.Audience_Metadata,''$.additionalBatches'')
				with 
				(
					batchId int ''$.batchId''
				)r
			) THEN '+CAST(@User_Already_Present_In_The_Batch AS NVARCHAR(10))+'
			WHEN U.User_Contexts NOT LIKE ''%2%'' THEN '+CAST(@No_Access AS NVARCHAR(10))+'
			WHEN '+CAST(@allowedUserIdsForAdminAccessCount AS NVARCHAR(20))+' > 0 AND (u.User_Id NOT IN (SELECT * FROM dbo.GetAllowedUserIdsForAdminAccess('+CAST(@adminUserId AS NVARCHAR(20))+'))) THEN '+CAST(@Restricted_User AS NVARCHAR(10))+'
			ELSE 0
		END AS ReasonCode
	) R
	WHERE R.ReasonCode > 0'

EXEC(@query)

END

GO
---- End of Script 6


IF NOT EXISTS (
    SELECT 1
FROM application_settings 
    CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.skillBuilderConfiguration'))
WHERE setting_id = 42)
BEGIN
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.skillBuilderConfiguration', JSON_QUERY(N'{"enabled": false}'))
    WHERE setting_id = 42
END 
GO
---- End of Script 7


/*
DROP TABLE IF EXISTS #programCategoryExistRecs
DROP TABLE IF EXISTS #programCategoryRecs

CREATE TABLE #programCategoryExistRecs
(
	existingProgramCategoryId INT
)

CREATE TABLE #programCategoryRecs
(
	programCategoryId INT
)

-- Getting Prgoram Category Ids in LXP Skill Categories --
INSERT INTO #programCategoryRecs
Select value as programCategoryId from  Application_Settings
CROSS APPLY OPENJSON(Setting_Value ,'$.skillCategoryIds')
where Setting_Id = 47

INSERT INTO #programCategoryExistRecs
Select programCategoryId From #programCategoryRecs
EXCEPT
Select Distinct Program_Category_Id From Programs Where Program_Category_Id != 0

IF (Select Count(existingProgramCategoryId) From #programCategoryExistRecs) > 0
BEGIN
	PRINT 'Added skillCategoryIds in Application_Settings is not available in Program Category, Please check and update';
END
ELSE 
	DROP TABLE IF EXISTS #programContainingSkillRecs

	CREATE TABLE #programContainingSkillRecs
	(
		programId INT
	)

	-- Getting Program which containing only Skills or Mapped to Competency_Level --
	INSERT INTO #programContainingSkillRecs
	Select Distinct S.Program_Id as programId FROM SKILLS S
	where S.disprz_skill_Id > 0
	Group By S.Program_Id
	Having Count(S.Skill_Id) = (Select Count(SK.Skill_Id) from Skills SK Where SK.Program_Id = S.Program_Id)
	Union
	Select Distinct S.Program_Id as programId FROM SKILLS S
	Join Competency_Levels CL on S.Skill_Id = CL.Associated_skill_id 
	where CL.Associated_skill_id > 0 And S.disprz_skill_Id is null
	Group By S.Program_Id
	Having Count(Distinct CL.Associated_skill_id) = (Select Count(SK.Skill_Id) from Skills SK Where SK.Program_Id = S.Program_Id And SK.disprz_skill_Id is null)
	Union
	Select Distinct P.Program_Id as programId FROM Programs P
	Inner Join #programCategoryRecs PC on P.Program_Category_Id = PC.programCategoryId
	where P.Program_Skills_Count = 0

	Update P
	SET Program_Type = 2
	From Programs P
	Inner Join #programCategoryRecs PC on P.Program_Category_Id = PC.programCategoryId
	Inner Join #programContainingSkillRecs PCS on P.Program_Id = PCS.programId 
	WHERE Program_Type = 1 AND (select count(1) from skills where program_Id = program_id) > 0
GO
*/
---- End of Script 8
