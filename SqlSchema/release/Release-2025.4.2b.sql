

/****** Object:  StoredProcedure [dbo].[GetScormReportByQuestions]    Script Date: 7/30/2022 6:51:23 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetScormReportByQuestions]
	@activityIds NVARCHAR(MAX),
	@adminUserId INT,
	@userName NVARCHAR(150) = NULL,
	@firstName NVARCHAR(150) = NULL,
	@lastName NVARCHAR(150) = NULL,
	@email NVARCHAR(150) = NULL,
	@userNameEncrypted NVARCHAR(150) = NULL,
	@emailEncrypted NVARCHAR(150) = NULL,
	@udfFilterJson NVARCHAR(MAX) = NULL,
	@userStatus INT,
	@batchIdsJson NVARCHAR(MAX) = NULL
AS
BEGIN

--Declare @activityIds nvarchar(max) = '97450'
--Declare @adminUserId INT = 1

--DROP TABLE if exists #tblQuestionInteractions
--DROP TABLE if exists #tblQuestionsIds
--DROP TABLE if exists #tblCompletedAnalytics
--DROP TABLE if exists #tblNotCompletedAnalytics
--DROP TABLE if exists #tblActivityIds
--DROP TABLE if exists #tblAllowedUSerIds
--DROP TABLE if exists #tblAnalyticsIds
--DROP TABLE if exists #tblInputBatchIds
--DROP TABLE if exists #tblModuleUserIds
--DROP TABLE if exists #tblTempAllowedUserIds

--IF OBJECT_ID('tempdb..#tblQuestionInteractions') IS NOT NULL
--    DROP TABLE #tblQuestionInteractions

--IF OBJECT_ID('tempdb..#tblQuestionsIds') IS NOT NULL
--    DROP TABLE #tblQuestionsIds

--IF OBJECT_ID('tempdb..#tblCompletedAnalytics') IS NOT NULL
--DROP TABLE #tblCompletedAnalytics


--IF OBJECT_ID('tempdb..#tblNotCompletedAnalytics') IS NOT NULL
--    DROP TABLE #tblNotCompletedAnalytics

DECLARE @moduleId INT
	DECLARE @ColumnEncrytpionEnabled BIT
		SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

CREATE TABLE #tblQuestionInteractions
(
Id INT IDENTITY(1,1),
Analytics_Id INT,
User_Id INT,
Question_Id nvarchar(400),
Result nvarchar(50),
Start_Time DATETIME
)

CREATE CLUSTERED INDEX clIndx_tblQuestionInteractions ON #tblQuestionInteractions (Question_Id);

CREATE TABLE #tblActivityIds
(
  Activity_Id INT
);

CREATE TABLE #tblQuestionsIds
(
Question_Id nvarchar(MAX)
)

CREATE TABLE #tblCompletedAnalytics
(
Analytics_Id INT,
User_Id INT,
RowNumber INT
)

CREATE TABLE #tblNotCompletedAnalytics
(
Analytics_Id INT,
RowNumber INT
)

CREATE TABLE #tblInputBatchIds
	(
		batchId INT
	)
CREATE TABLE #tblModuleUserIds
	(
		User_Id INT
	)

INSERT INTO #tblActivityIds
  SELECT value from openjson(@activityIds)

CREATE TABLE #tblTempAllowedUserIds
(
	userId INT
)

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

SET @moduleId = (SELECT TOP 1 Module_Id from Module_Activities_Mapping MAM
					 JOIN #tblActivityIds on MAM.Activity_ID = #tblActivityIds.Activity_Id)

DECLARE @isUserFilterApplied BIT = 0;
	IF(@udfFilterJson IS NOT NULL OR  @firstName IS NOT NULL OR @lastName IS NOT NULL OR @userName IS NOT NULL OR @email IS NOT NULL OR @userStatus IS NOT NULL)
	BEGIN
		SET @isUserFilterApplied = 1;
	END

	if(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
	BEGIN
		INSERT INTO #tblTempAllowedUserIds
			EXEC FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameEncrypted,@emailEncrypted,null,@userStatus,null,1,null,null,null,null
	END
	ELSE
	BEGIN
		INSERT INTO #tblTempAllowedUserIds
			EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,@userStatus,null,1,null,null,null,null
	END
	
DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblTempAllowedUserIds);

IF(@allowedUserCount = 0 AND @isUserFilterApplied = 0)
BEGIN
INSERT INTO #tblTempAllowedUserIds
  Select Distinct User_Id from Learner_Activity_Analytics
	 JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
END


IF(@batchIdsJson IS NOT NULL)
BEGIN
	INSERT INTO #tblInputBatchIds
		SELECT value FROM OPENJSON(@batchIdsJson)

	INSERT INTO #tblAllowedUserIds
		SELECT User_Id
		FROM   Module_Audiences 
		CROSS APPLY (
			SELECT 
				JSON_VALUE(Audience_Metadata, '$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata, '$.batchId') AS batchId

			UNION ALL
			SELECT 
				participantMode,
				batchId
		FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta
		JOIN #tblInputBatchIds tb on audMeta.batchId = tb.batchId
		JOIN #tblTempAllowedUserIds ttau on ttau.userId = User_Id
		WHERE  Module_ID = @moduleId


END
ELSE 
BEGIN
	INSERT INTO #tblAllowedUserIds
		SELECT * FROM #tblTempAllowedUserIds
END


insert into #tblCompletedAnalytics
select distinct
Analytics_Id,
User_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY End_Time DESC) AS Row_Number
From Learner_Activity_Analytics
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
Inner Join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
WHERE Ccl_Is_Meta_Data_Valid = 1 AND (Ccl_Completion_Status IN ('completed', 'passed') or Ccl_Success_Status IN ('completed', 'passed'))


insert into #tblNotCompletedAnalytics
select distinct 
Learner_Activity_Analytics.Analytics_Id,
ROW_NUMBER() OVER (PARTITION BY Learner_Activity_Analytics.User_Id ORDER BY Start_Time DESC) AS Row_Number
from Learner_Activity_Analytics
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
Left Join #tblCompletedAnalytics on #tblCompletedAnalytics.User_Id = #tblAllowedUserIds.userId
where Ccl_Is_Meta_Data_Valid = 1 AND #tblCompletedAnalytics.User_Id is null


Create table #tblAnalyticsIds(analyticsId int)

Insert into #tblAnalyticsIds
select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
union 
select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1

insert into #tblQuestionInteractions  

select 
Learner_Activity_Analytics.Analytics_Id,
User_Id,
JSON_VALUE(value,'$.id') as id,
JSON_VALUE(value,'$.result') as result,
Start_Time
from Learner_Activity_Analytics
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
Inner Join #tblAnalyticsIds on Learner_Activity_Analytics.Analytics_Id = #tblAnalyticsIds.analyticsId
CROSS APPLY  OPENJSON(JSON_QUERY(Meta_Data, '$.cmi.interactions')) 
where Ccl_Is_Meta_Data_Valid = 1 AND value IS NOT NULL AND value <> '' AND ISJSON(value) > 0  and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or JSON_VALUE(iif(ISJSON(value) > 0,value,'{}') ,'$.id') like '%_0_0')


insert into #tblQuestionsIds

select 
distinct Question_Id 
from #tblQuestionInteractions
order by Question_Id

select
'Question ' + cast(ROW_NUMBER() OVER (ORDER BY Question_Id ASC) as varchar(4)) AS Question,
(
	select COUNT(DISTINCT User_Id) from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
) as numberOfUsersAnswered,
(
	select COUNT(DISTINCT User_Id) from
	(
		select 
		User_Id,
		Result,
		ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
		from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
	)a where result = 'correct' and Row_Number = 1
) as numberAnsweredFirst,
(
	select COUNT(DISTINCT User_Id) from
	(
		select 
		User_Id,
		Result,
		ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
		from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
	)a where result = 'correct' and Row_Number > 1 and User_Id in
	(
		select User_Id from
		(
			select 
			User_Id,
			Result,
			ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
			from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
		)a where result <> 'correct' and Row_Number = 1
	)
) as numberAnsweredInSecondOrMore
from
#tblQuestionsIds 
order by Question_Id
END
GO
---- End of Script 1


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetScormReportByUser]
(
    @activityIds NVARCHAR(MAX),
	@adminUserId INT,
	@offSet INT = 0,
	@fetchCount INT = 10,
	@isReport BIT = 0,
	@orderBy NVARCHAR(100) = 'userDisplayName',
	@orderType NVARCHAR(10) = 'ASC',
	@userName NVARCHAR(150) = NULL,
	@firstName NVARCHAR(150) = NULL,
	@lastName NVARCHAR(150) = NULL,
	@email NVARCHAR(150) = NULL,
	@userNameEncrypted NVARCHAR(150) = NULL,
	@emailEncrypted NVARCHAR(150) = NULL,
	@udfFilterJson NVARCHAR(MAX) = NULL,
	@searchText NVARCHAR(150) = NULL,
	@searchTextEncrypted NVARCHAR(150) = NULL,
	@userStatus INT,
	@batchIdsJson NVARCHAR(MAX) = NULL,
	@completionStatus INT = NULL,
	@totalCount INT OUTPUT
)
AS
BEGIN

	DECLARE @aliasUserName NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'userName','[User Id]')
	DECLARE @aliasUserStatus NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'userStatus','[User Status]')
	DECLARE @aliasUserDisplayName NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'userDisplayName','[User Name]')
	DECLARE @aliasStartDate NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'startDate','[Start Date]')
	DECLARE @aliasEndDate NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'endDate','[End Date]')
	DECLARE @aliasLanguage NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'Language','[Language]')
	DECLARE @aliasQuizResult NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'quizResult','[Quiz Result]')
	DECLARE @aliasIsCompleted NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'isCompleted','[Is Completed]')
	DECLARE @aliasScore NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'score','[Score]')

	IF @orderBy IS NOT NULL AND @orderBy in ('[quizResult]', '[score]')
    BEGIN
        SET @orderBy = 'cast(left(' + @orderBy + ',charindex(''/'', ' + @orderBy + ')-1 ) as decimal)'
    END
    ELSE
    BEGIN
        SET @orderBy = @orderBy
    END

	DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX) = null
	DECLARE @moduleId INT = null
	DECLARE @isScorm BIT = 0
	DECLARE @ColumnEncrytpionEnabled BIT = null

	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

	-- DROP TABLE IF EXISTS #tblActivityIds
	-- DROP TABLE IF EXISTS #tblFilteredUserIds
	-- DROP TABLE IF EXISTS #tblScormDetails
	-- DROP TABLE IF EXISTS #tblQuestionInteractions
	-- DROP TABLE IF EXISTS #tblActivityUserIds
	-- DROP TABLE IF EXISTS #tblModuleUserIds
	-- DROP TABLE IF EXISTS #tblInputBatchIds
	-- DROP TABLE IF EXISTS #tempUserIds

    CREATE TABLE #tblActivityIds
	(
		activityId INT
	)
	
	CREATE TABLE #tblFilteredUserIds
	(
		User_Id INT
	)

	CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);

	CREATE TABLE #tblScormDetails
	(
		User_Id INT,
		Activity_Id INT,
		Is_Completed BIT,
		Raw_Score DECIMAL(5,2),
		Max_Score DECIMAL(5,2),
		Start_Time DATETIME,
		End_Time DATETIME,
		Content_Language nvarchar(50)
	)

	CREATE TABLE #tblQuestionInteractions
	(
		User_Id INT,
		Activity_Id INT,
		All_Question_Count INT,
		Correct_Question_Count INT
	)

	CREATE TABLE #tblActivityUserIds
	(
		User_Id INT,
		Activity_Id INT
	)

	CREATE TABLE #tblInputBatchIds
	(
		batchId INT
	)
	
	CREATE TABLE #tblModuleUserIds
	(
		User_Id INT
	)

	SELECT 
        @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') + columnName
	FROM (
        SELECT 
            Field_Id, 
            CASE 
                WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST(Field_ID AS VARCHAR(10)) 
                ELSE 'List_Item_Value_' + CAST(Field_ID AS VARCHAR(10)) 
            END + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'), Field_Name) + ']' AS columnName 
        FROM Organisation_Meta_Data_Definitions
    ) AS columnNames;

	INSERT INTO #tblActivityIds
	SELECT 
        value 
    FROM OPENJSON(@activityIds)

	SET @moduleId = (
        SELECT 
            TOP 1 Module_Id 
        FROM Module_Activities_Mapping MAM
		JOIN #tblActivityIds 
            ON MAM.Activity_ID = #tblActivityIds.activityId
    )

	SET @isScorm = (
        SELECT 
            count(1) 
        FROM Document_Activity_Pages dap
        JOIN #tblActivityIds ta 
            on dap.activity_Id = ta.activityId 
        WHERE dap.Page_Url LIKE '%imsmanifest.xml'
    )

    DECLARE @isUserFilterApplied BIT = 0;
	IF(@udfFilterJson IS NOT NULL OR  @firstName IS NOT NULL OR @lastName IS NOT NULL OR @userName IS NOT NULL OR @email IS NOT NULL OR @userStatus IS NOT NULL OR @searchText IS NOT NULL)
	BEGIN
		SET @isUserFilterApplied = 1;
	END

	IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
	BEGIN
		INSERT INTO #tblFilteredUserIds
		EXEC FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameEncrypted,@emailEncrypted,null,@userStatus,null,1,@searchTextEncrypted,null,null,null,null,null,@moduleId
	END
	ELSE
	BEGIN
		INSERT INTO #tblFilteredUserIds
		EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,@userStatus,null,1,@searchText,null,null,null,null,null,@moduleId
	END

	

	IF(0 = (SELECT COUNT(1) FROM #tblFilteredUserIds) AND @isUserFilterApplied = 0)
    BEGIN
        INSERT INTO #tblFilteredUserIds
            SELECT User_Id FROM Module_Audiences WHERE Module_Id = @moduleId
    END

    DECLARE @userInsertFromQuery NVARCHAR(MAX) = N'
        FROM Users AS U
        INNER JOIN #tblFilteredUserIds AS TFU 
            ON TFU.User_Id = U.User_Id 
    ';

    DECLARE @orderQuery NVARCHAR(MAX) = N' ORDER BY ' + IIF('true' = @ColumnEncrytpionEnabled,' U.User_Id', IIF(@isReport = 0, ISNULL(@orderBy, '[userDisplayName]'), '[User Name]' )) 
											+ ' '  + 
										IIF(@isReport = 0, ISNULL(@orderType,'ASC'), 'ASC')
						
	DECLARE @fetchQuery NVARCHAR(MAX) = (
        CASE 
            WHEN @isReport = 0 
                THEN
                    '
                        OFFSET ' + ISNULL(cast(@offset AS VARCHAR(20)),'0') + ' ROWS 
                        FETCH NEXT ' + ISNULL(cast(@fetchCount AS VARCHAR(20)),'2000000000') + ' ROWS ONLY
                    '
            ELSE
            ''
        END
    );

    DECLARE @whereQuery NVARCHAR(MAX) = IIF(@completionStatus IS NULL, '', ' where ' + @aliasIsCompleted +' = '+CAST(@completionStatus AS VARCHAR(20)))
    
    DECLARE @userDeleteQuery NVARCHAR(MAX) = N'
        DELETE #tblFilteredUserIds
        WHERE User_Id NOT IN (
            SELECT User_ID 
            FROM (
                SELECT 
                    U.User_Id,
                    U.User_Name AS [UserName],
                    U.User_Status AS [userStatus],
                    U.Display_Name AS [userDisplayName]
                '+ @userInsertFromQuery + @orderQuery + @fetchQuery +'
            ) AS Res
        )
    ';

    DECLARE @countQuery NVARCHAR(MAX)= 'SELECT @totalCount = COUNT(1)'+ @userInsertFromQuery;

    IF @isReport = 0 AND @completionStatus IS NULL
    BEGIN
        EXEC sp_Executesql @CountQuery, N'@totalCount INT OUTPUT', @totalCount OUTPUT
        EXEC(@userDeleteQuery);
    END

	IF(@batchIdsJson IS NULL)
    BEGIN
        INSERT INTO #tblModuleUserIds
            SELECT tu.User_Id FROM #tblFilteredUserIds tu
            JOIN  Module_Audiences ma on ma.User_Id = tu.User_Id
            WHERE Module_Id = @moduleId
    END
	ELSE
    BEGIN
        INSERT INTO #tblInputBatchIds
        SELECT value FROM OPENJSON(@batchIdsJson)

        INSERT INTO #tblModuleUserIds
        SELECT tu.User_Id
        FROM Module_Audiences 
        CROSS APPLY (
            SELECT 
                JSON_VALUE(Audience_Metadata, '$.participantMode') AS participantMode,
                JSON_VALUE(Audience_Metadata, '$.batchId') AS batchId

            UNION ALL

            SELECT 
                participantMode,
                batchId
            FROM OPENJSON(Audience_Metadata, '$.additionalBatches') 
            WITH (
                participantMode INT '$.participantMode', 
                batchId INT '$.batchId'
            )
        ) AS audMeta
        JOIN #tblInputBatchIds tb 
            ON audMeta.batchId = tb.batchId
        JOIN #tblFilteredUserIds tu 
            ON Module_Audiences.User_Id = tu.User_Id
        WHERE Module_ID = @moduleId
    END

	INSERT INTO #tblActivityUserIds
    SELECT 
        DISTINCT 
        laa.User_Id,
        #tblActivityIds.activityId
    FROM Learner_Activity_Analytics laa 
    JOIN #tblActivityIds 
        ON laa.Activity_Id = #tblActivityIds.activityId
    JOIN #tblFilteredUserIds 
        ON laa.User_Id = #tblFilteredUserIds.User_Id
	
	INSERT INTO #tblScormDetails 
	SELECT 
		User_Id,
		activityId,
		MAX(CASE WHEN completion_status IN ('completed', 'passed') OR success_status IN ('completed', 'passed') THEN 1 ELSE 0 END) AS isCompleted,
		MAX(rawScore),
		MAX(maxScore), 
		MIN(startTime),
		MAX(endTime),
		MAX(contentLanguage)
	FROM (
		SELECT
			tfu.User_Id,
			ta.activityId,
			laav.Ccl_Completion_Status as completion_status,
			laav.Ccl_Success_Status as success_status,
			FIRST_VALUE(RTRIM(REPLACE(JSON_VALUE(laav.Meta_Data, '$.cmi.score.raw'), '.00', ' '))) OVER (PARTITION BY tfu.User_Id, ta.activityId ORDER BY laav.Start_Time DESC) AS rawScore,
			FIRST_VALUE(RTRIM(REPLACE(JSON_VALUE(laav.Meta_Data, '$.cmi.score.max'), '.00', ' '))) OVER (PARTITION BY tfu.User_Id, ta.activityId ORDER BY laav.Start_Time DESC) AS maxScore, 
			laav.Start_Time AS startTime,
			laav.End_Time AS endTime,
			JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') AS contentLanguage
		FROM #tblFilteredUserIds AS tfu
		JOIN Learner_Activity_Analytics AS laav
			ON tfu.User_Id = laav.User_Id 
		JOIN #tblActivityIds AS ta 
			ON laav.Activity_Id = ta.activityId 
		JOIN Module_Activities_Mapping AS mam 
			ON laav.Activity_Id = mam.Activity_ID
        WHERE 
            laav.Ccl_Is_Meta_Data_Valid = 1
	) AS Res 
	GROUP BY 
		User_Id, 
		activityId


	INSERT INTO #tblQuestionInteractions 
    SELECT 
        User_Id,
        Activity_ID,
        COUNT(DISTINCT id) AS allQuestionCount,
        COUNT(DISTINCT CASE WHEN result = 'correct' THEN id END) AS correctQuestionCount
    FROM (
        SELECT 
            laav.User_Id,
            laav.Activity_ID,
            JSON_VALUE(value,'$.id')  AS id,
            JSON_VALUE(value,'$.result')  AS result
        FROM Learner_Activity_Analytics AS laav
        JOIN #tblActivityIds AS ta 
            ON laav.Activity_Id = ta.activityId
        JOIN #tblFilteredUserIds AS tfu
            ON tfu.User_Id = laav.User_Id 		
        CROSS APPLY OPENJSON(JSON_QUERY(laav.Meta_Data, '$.cmi.interactions'))
        WHERE 
            laav.Ccl_Is_Meta_Data_Valid = 1 AND
            value IS NOT NULL AND 
            value <> '' AND 
            ISJSON(value) > 0 AND
            (DB_NAME() ! = 'Skilltron_DelhiveryV2' OR JSON_VALUE(IIF(ISJSON(value) > 0, value, '{}') ,'$.id') like '%_0_0')
    ) AS Res
    GROUP BY
        User_Id,
		ActivitY_ID


	DECLARE @ColumnQuery NVARCHAR(MAX) = '*' 

	DECLARE @FromQuery NVARCHAR(MAX) = N'
        FROM (
            SELECT ' + 
                IIF(@isReport = 0, 'DISTINCT Users.User_Id AS userId,', '') + 
                'User_Name AS ' + @aliasUserName +
				IIF(@isReport = 0, ', Users.User_Status AS userStatus', ',CASE WHEN Users.User_Status = 1 THEN ''Active'' WHEN Users.User_Status = 2 THEN ''Inactive'' WHEN Users.User_Status = 3 THEN ''Locked'' ELSE ''Active'' END AS '+ @aliasUserStatus) + ',
				Display_Name AS ' +  @aliasUserDisplayName + ',
                TSD.Start_Time AS ' + @aliasStartDate + ',
                TSD.Content_Language AS [Language],
                (
                    case when exists
                    (
                        select Completed_On from Learner_Activity_Completion 
                        JOIN #tblActivityIds on Learner_Activity_Completion.Activity_Id = #tblActivityIds.activityId
                        where User_Id = Users.User_Id and Learner_Activity_Completion.Activity_Id = laa.activity_id
                    )
                    then
                    (
                        select MAX(Completed_On) from Learner_Activity_Completion 
                        JOIN #tblActivityIds on Learner_Activity_Completion.Activity_Id = #tblActivityIds.activityId
                        where User_Id = Users.User_Id and Learner_Activity_Completion.Activity_Id = laa.activity_id
                    )
                    else
                    (
                        TSD.End_Time
                    )
                    end
                ) AS ' + @aliasEndDate + ',
				CONCAT(CAST(ISNULL(TQI.Correct_Question_Count, 0) AS VARCHAR(10)), ''/'', CAST(ISNULL(TQI.All_Question_Count, 0) AS VARCHAR(10))) AS ' + @aliasQuizResult + ',
                (
                    CASE WHEN '+CAST(@isScorm as VARCHAR(10))+' = 0 and EXISTS
                    (
                        select User_Id from Learner_Activity_Completion lac
                        join #tblActivityIds ta on ta.activityId = lac.Activity_Id
                        where lac.User_Id = Users.User_Id
                    )
                    THEN CAST(1 AS bit) 
                    WHEN '+CAST(@isScorm as VARCHAR(10))+' = 1 and EXISTS
                    (
                        SELECT TSD.User_Id WHERE TSD.Is_Completed = 1
                    )
                    THEN
                    CAST(1 AS bit)
                    ELSE
                    CAST(0 AS bit)
                    END
                ) AS ' + @aliasIsCompleted + ',
                IIF(ISNULL(TSD.Max_Score, 0) > 0, CONCAT(CAST(ISNULL(RTRIM(REPLACE(CAST(TSD.Raw_Score AS DECIMAL(5,2)), ''.00'','' '')), 0) AS NVARCHAR(100)), ''/'', CAST(ISNULL(RTRIM(REPLACE(CAST(TSD.Max_Score AS DECIMAL(5,2)), ''.00'','' '')), 0) AS NVARCHAR(100))), CAST(ISNULL(RTRIM(REPLACE(CAST(TSD.Raw_Score AS DECIMAL(5,2)), ''.00'','' '')), 0) AS NVARCHAR(100))) AS '+ @aliasScore + ','
                + @UdfSummaryColumnName + '
			FROM Users 
			INNER JOIN #tblModuleUserIds AS ma 
                ON ma.User_Id = Users.User_Id 
			LEFT JOIN #tblActivityUserIds laa 
                ON ma.User_Id = laa.User_Id
			LEFT JOIN UDF_Summary
                ON Users.User_Id = UDF_Summary.User_Id
            LEFT JOIN #tblScormDetails AS TSD
                ON TSD.User_Id = ma.User_Id AND TSD.Activity_Id = laa.Activity_Id
            LEFT JOIN #tblQuestionInteractions AS TQI
                ON TQI.User_Id = ma.User_Id AND TQI.Activity_Id = laa.Activity_Id
        ) AS innerTable';


    IF @isReport = 1 OR @completionStatus IS NOT NULL
    BEGIN
        SET @countQuery = 'SELECT @totalCount = COUNT(1)'+ @FromQuery + @whereQuery;
        EXEC sp_Executesql @CountQuery, N'@totalCount INT OUTPUT', @totalCount OUTPUT
    END

	DECLARE @Query NVARCHAR(MAX)= 'SELECT '+@ColumnQuery + @FromQuery + @whereQuery + @orderQuery;
	EXEC(@Query)

END
GO
---- End of Script 2


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE OR ALTER PROCEDURE [dbo].[GetBuzzPostsForCorp]
	@userId INT,
	@programId INT,
	@latestBuzzId INT,
	@buzzPostType INT,
	@offset INT,
	@rowCount INT,
	@totalBuzzCount INT = 0,
	@returnData BIT = 1,
	@contextIds NVARCHAR(MAX),
	@relevanceFilters NVARCHAR(MAX),
	@shareType INT,
	@isDraftIncluded BIT = 1,
	@sortType INT = 0,
	@dateFilterType INT = 0,
	@searchText NVARCHAR(MAX),
    @fromTimePeriod DATETIME = NULL,
    @toTimePeriod DATETIME = NULL
AS
BEGIN

    -- DROP TABLE IF EXISTS #tblRelevancePosts
    SET @searchText =  REPLACE(@searchText,'''','''''')
    DECLARE @isTimePeriodFilterApplied bit = CASE WHEN @fromTimePeriod IS NOT NULL AND @toTimePeriod IS NOT NULL THEN 1 ELSE 0 END
    DECLARE @inludeAllShareTypes AS BIT;
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @OrderByQuery AS NVARCHAR (MAX);
    DECLARE @OrdeByType AS NVARCHAR (100);
    DECLARE @DateFilterQuery AS NVARCHAR (MAX);
    DECLARE @RelevanceQuery AS NVARCHAR (MAX);
    DECLARE @CommentedQuery AS NVARCHAR (MAX);
    DECLARE @searchQuery AS NVARCHAR (MAX);
    DECLARE @getAllPosts AS BIT;

    SET @inludeAllShareTypes = 0;
    SET @CommentedQuery = '';
    SET @getAllPosts = 0;

    IF (@shareType IS NULL)
        SET @inludeAllShareTypes = 1;

    IF (@relevanceFilters IS NULL
        OR LEN(@relevanceFilters) = 0)
        SET @getAllPosts = 1;
        
    DECLARE @tblContextIdsCount AS INT;
    SET @tblContextIdsCount = 0;

    DECLARE @tblContextIds TABLE (
        Context_Id INT);
    DECLARE @tblRelevanceIds TABLE (
        Relevance_Id INT);
    IF (@contextIds IS NOT NULL
        AND LEN(@contextIds) > 0)
        BEGIN
            INSERT INTO @tblContextIds
            SELECT Item
            FROM   UTIL_SplitString(@contextIds, ',');
            SELECT @tblContextIdsCount = COUNT(*)
            FROM   @tblContextIds;
        END

    IF (@relevanceFilters IS NOT NULL
        AND LEN(@relevanceFilters) > 0)
        BEGIN
            INSERT INTO @tblRelevanceIds
            SELECT Item
            FROM   UTIL_SplitString(@relevanceFilters, ',');
        END

    DECLARE @canIncludeMyPosts AS BIT;
    DECLARE @canIncludeOtherPosts AS BIT;
    DECLARE @canIncludeCommentedPosts AS BIT;
    SET @canIncludeMyPosts = 0;
    SET @canIncludeOtherPosts = 0;
    SET @canIncludeCommentedPosts = 0;
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 1)
        BEGIN
            SET @canIncludeMyPosts = 1;
        END
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 2)
        BEGIN
            SET @canIncludeOtherPosts = 1;
        END
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 3)
        BEGIN
            SET @canIncludeCommentedPosts = 1;
        END
    IF (@canIncludeMyPosts = 1
        AND @canIncludeOtherPosts = 1)
        BEGIN
            SET @getAllPosts = 1;
        END
    IF OBJECT_ID('tempdb..#tblProgramIds') IS NOT NULL
        DROP TABLE #tblProgramIds;
    IF OBJECT_ID('tempdb..#tblBuzzPosts') IS NOT NULL
        DROP TABLE #tblBuzzPosts;
    CREATE TABLE #tblProgramIds (
        Program_Id INT
    );
    CREATE TABLE #tblBuzzPosts (
        BuzzPost_Id INT           ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );

    CREATE TABLE #tblRelevancePosts (
        BuzzPost_Id INT
    );

    IF @programId IS NOT NULL
        INSERT INTO #tblProgramIds
        SELECT @programId AS Program_Id;
    ELSE
        INSERT INTO #tblProgramIds
        SELECT DISTINCT Program_Id
        FROM   Skill_Users_Mapping
               INNER JOIN
               Skills
               ON Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
        WHERE  User_Id = @userId;
    IF @inludeAllShareTypes = 1
       OR @shareType = 1
        BEGIN
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status, contextName)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Program_Name AS contextName
            FROM   BuzzPosts
            INNER JOIN Programs ON Programs.Program_Id = BuzzPosts.Buzz_Context_Id
            WHERE  BuzzPost_Share_Type = 1
                   AND ((@tblContextIdsCount = 0
                         AND Buzz_Context_Id IN (SELECT Program_Id
                                                 FROM   #tblProgramIds))
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 3
        BEGIN
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status,contextName)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Skill_Name AS contextName
            FROM   BuzzPosts
                   INNER JOIN
                   Skill_Users_Mapping
                   ON BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID
                      AND BuzzPost_Share_Type = 3
                   INNER JOIN
                   Skills
                   ON Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
            WHERE  BuzzPost_Share_Type = 3
                   AND Skill_Users_Mapping.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 7
        BEGIN
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status, contextName, contextImage)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Module_Name AS contextName,
                   Module_Image_URL AS moduleImage
            FROM   BuzzPosts
                   INNER JOIN
                   Module_Audiences
                   ON BuzzPosts.Buzz_Context_Id = Module_Audiences.Module_ID
                      AND BuzzPost_Share_Type = 7
                   INNER JOIN
                   Modules
                   ON Modules.Module_ID = Module_Audiences.Module_ID
            WHERE  BuzzPost_Share_Type = 7
                   AND Module_Audiences.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
                   
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status, contextName, contextImage)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Module_Name AS contextName,
                   Module_Image_URL AS moduleImage
            FROM   BuzzPosts
                   INNER JOIN
                   Modules
                   ON Modules.Module_ID = BuzzPosts.Buzz_Context_Id
                   INNER JOIN
                   Skill_Users_Mapping AS SU
                   ON SU.Skill_ID = Modules.Skill_ID
                      AND User_Context_Id = 1
                   INNER JOIN
                   Skills AS S
                   ON S.Skill_ID = SU.Skill_Id
            LEFT JOIN #tblBuzzPosts AS TBP 
                ON TBP.BuzzPost_Id = BuzzPosts.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 7
                   AND SU.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND BuzzPosts.Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND TBP.BuzzPost_Id IS NULL
                   AND BuzzPosts.BuzzPost_Id > ISNULL(0, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 2
       OR @shareType = 1
        BEGIN
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status)
            SELECT DISTINCT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status
            FROM   BuzzPosts
                   INNER JOIN
                   BuzzPost_Audience
                   ON BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 2
                   AND (BuzzPost_Audience.User_Id = @userId
                        OR BuzzPosts.Created_By = @userId)
                   AND (BuzzPost_Type != 1
                        OR Buzz_Context_Id IN (SELECT Program_Id
                                               FROM   #tblProgramIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 4
        BEGIN
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status, contextName)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Team_Name AS contextName
            FROM   BuzzPosts
                   INNER JOIN
                   Team_Members
                   ON BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id
                      AND BuzzPost_Share_Type = 4
                   INNER JOIN
                   Teams
                   ON Team_Members.Team_Id = Teams.Team_Id
            WHERE  BuzzPost_Share_Type = 4
                   AND (@tblContextIdsCount = 0
                        OR Teams.Team_Id IN (SELECT Context_Id
                                             FROM   @tblContextIds))
                   AND Member_Id = @userId
                   AND Member_Status = 2
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 5
        BEGIN
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status
            FROM   BuzzPosts
            WHERE  BuzzPost_Share_Type = 5
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 6
        BEGIN
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status
            FROM   BuzzPosts
                   INNER JOIN
                   BuzzPost_Audience
                   ON BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 6
                   AND (BuzzPost_Audience.User_Id = @userId
                        OR (BuzzPosts.Created_By = @userId
                            AND BuzzPost_MetaData NOT LIKE '%journey%'))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @isDraftIncluded = 1
        BEGIN
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status
            FROM   BuzzPosts
            WHERE  (@inludeAllShareTypes = 1
                    OR BuzzPosts.BuzzPost_Share_Type = @shareType)
                   AND (@tblContextIdsCount = 0
                        OR (BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id
                                                          FROM   @tblContextIds)))
                   AND BuzzPosts.Created_By = @userId
                   AND Status = 1
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    SET @totalBuzzCount = (SELECT COUNT(1)
                           FROM   #tblBuzzPosts);
    SET @OrdeByType = CASE WHEN @sortType % 2 = 0 THEN 'asc' ELSE 'desc' END;
    SET @OrderByQuery = (CASE WHEN @sortType < 2 THEN 'order by BuzzPosts.Status,isUnRead desc,BuzzPosts.Updated_On desc' WHEN @sortType < 4 THEN 'order by BuzzPosts.Updated_On ' + @OrdeByType WHEN @sortType < 6 THEN 'order by BuzzPosts.Created_On ' + @OrdeByType WHEN @sortType < 8 THEN 'order by BuzzPosts.View_Count ' + @OrdeByType WHEN @sortType < 10 THEN 'order by BuzzPosts.Text_Reply_Count ' + @OrdeByType ELSE '' END);
    SET @DateFilterQuery = (
    CASE
     WHEN @isTimePeriodFilterApplied = 1 THEN 'where BuzzPosts.Created_On > ''' + CAST(@fromTimePeriod AS VARCHAR(50)) + ''' AND BuzzPosts.Created_On < ''' + CAST(@toTimePeriod AS VARCHAR(50)) + ''''
     WHEN @dateFilterType = 2 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)= 0' 
     WHEN @dateFilterType = 1 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)=1' 
     WHEN @dateFilterType = 4 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=7' 
     WHEN @dateFilterType = 5 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=30' 
     WHEN @dateFilterType = 6 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=90' 
     WHEN @dateFilterType = 7 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=180' 
     WHEN @dateFilterType = 8 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=365' 
     WHEN @dateFilterType = 9 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)>365' 
     ELSE '' 
    END);

    IF (@canIncludeCommentedPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT DISTINCT BuzzPost_Comments.BuzzPost_Id
            FROM   BuzzPost_Comments
                   INNER JOIN
                   BuzzPost_Views
                   ON BuzzPost_Comments.View_Id = BuzzPost_Views.View_Id
            WHERE  BuzzPost_Views.User_Id = @userId;
        END
    IF (@canIncludeMyPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT #tblBuzzPosts.BuzzPost_Id
            FROM   #tblBuzzPosts
            LEFT JOIN #tblRelevancePosts AS TRP 
                ON TRP.BuzzPost_Id = #tblBuzzPosts.BuzzPost_Id
            WHERE  Created_By = @userId
                   AND Status = 2 AND TRP.BuzzPost_Id IS NULL;
        END
    IF (@canIncludeOtherPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT #tblBuzzPosts.BuzzPost_Id
            FROM   #tblBuzzPosts
            LEFT JOIN #tblRelevancePosts AS TRP 
                ON TRP.BuzzPost_Id = #tblBuzzPosts.BuzzPost_Id
            WHERE  Created_By != @userId AND TRP.BuzzPost_Id IS NULL;
        END
    IF ((@searchText IS NULL
         OR @searchText = ''))
        SET @searchQuery = '';
    ELSE
        IF ((@DateFilterQuery IS NOT NULL
             AND @DateFilterQuery != ''))
            SET @searchQuery = ' and BuzzPosts.BuzzPost_Content LIKE ''%' + @searchText + '%'' ';
        ELSE
            SET @searchQuery = ' where BuzzPosts.BuzzPost_Content LIKE ''%' + @searchText + '%'' ';
    IF (@getAllPosts != 1)
        BEGIN
            SET @CommentedQuery = ' INNER JOIN #tblRelevancePosts ON BuzzPosts.BuzzPost_Id = #tblRelevancePosts.BuzzPost_Id ';
        END
SET @Query = N'
select 
BuzzPosts.BuzzPost_Id as buzzPostId,
BuzzPost_Content as buzzPostContent,
Buzz_Context_Id as buzzPostContextId,
BuzzPost_Share_Type as buzzPostShareType,
Buzz_Context_Type as buzzPostContextType,
BuzzPost_Type as buzzPostType,
BuzzPost_MetaData as buzzPostMetaData,
BuzzPosts.Created_On createdOn,
BuzzPosts.Updated_On as updatedOn,
BuzzPosts.Created_By as createdBy,
BuzzPosts.Status as status,
View_Count as viewCount,
Audio_Reply_Count as audioReplyCount,
Video_Reply_Count as videoReplyCount,
Text_Reply_Count as textReplyCount,
Reply_Count as totalReplyCount,
attachmentsJson.value as attachmentsJson,
isUnRead.value AS isUnRead,
Display_Name As authorName,
Profile_Pic as authorProfileImage,
(case when isUnRead.value = 1 then  BuzzPostComment.fullName end) as commentedName,
(case when isUnRead.value = 1 then  BuzzPostComment.commentedType end) as commentedType,
(case when isUnRead.value = 1 then  BuzzPostComment.commentedOn end) as commentedOn,
contextName,
contextImage
from BuzzPosts
inner join #tblBuzzPosts  on #tblBuzzPosts.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
inner join Users on BuzzPosts.Created_By = Users.User_Id
OUTER APPLY (
	select 
        BuzzPost_Id as buzzPostId,
        Attachment_Id as attachmentId,
        Attachment_MetaData as attachmentMetaData,
        File_Extn as fileExtension,
        Orginal_File_Url as fileUrl,
        Is_Downloadable as isDownloadable
	from BuzzPost_Attachments
	where BuzzPost_Id = BuzzPosts.BuzzPost_Id
	FOR JSON PATH
) as attachmentsJson(value)
OUTER APPLY (
    SELECT TOP 1 View_Id, Viewed_On AS LastViewedOn
    FROM BuzzPost_Views
    WHERE BuzzPost_Id = BuzzPosts.BuzzPost_Id AND User_Id = @userId
    ORDER BY Viewed_On DESC
) as bv
OUTER APPLY (
    SELECT TOP 1 Comment_Id, Commented_On AS LastCommentedOn
    FROM BuzzPost_Comments buzzcomment
    JOIN BuzzPost_Views buzzView ON buzzcomment.View_Id = buzzView.View_Id
    WHERE buzzcomment.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
    AND buzzView.User_Id != @userId
    ORDER BY buzzcomment.Commented_On DESC
) as bc
OUTER APPLY (
    SELECT 
    cast((
        case when BuzzPosts.Created_By = @userId 
        AND 
        (
            (bv.View_Id IS NULL AND bc.Comment_Id IS NOT NULL)
            OR 
            (bv.LastViewedOn < bc.LastCommentedOn)
        ) 
        then 1
        when Buzzposts.Created_By != @userId AND bv.View_Id IS NULL
        then 1
        else 0
        end
    ) as bit) as value
) AS isUnRead
OUTER APPLY (
    select top(1)  
        us.Display_Name as fullName,
		bc.Commented_On as commentedOn,
        (	
            case when bc.Reply_To_Comment_Id != 0

            then 0 

            else 1 

            end

        ) as commentedType

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tblBuzzPosts.BuzzPost_Id

	order by bc.Commented_On desc
) AS BuzzPostComment
' + @CommentedQuery + ' ' + @DateFilterQuery + @searchQuery + ' ' + @OrderByQuery + ' OFFSET ' + CAST (@offset AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY';
IF (@returnData = 1)
BEGIN
    EXECUTE sp_executesql
        @Query,
        N'@userId INT',
        @userId = @userId;
END
ELSE 
BEGIN
    SELECT * FROM #tblBuzzPosts WHERE 1 = 0
END

SELECT @totalBuzzCount AS totalBuzzCount;

END
GO
---- End of Script 3


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE MarkActivityAsComplete
	@activityId INT,
	@moduleId INT,
	@userId INT
AS
BEGIN


DECLARE @activityCompletionRowsAffectedCount INT = 0;
DECLARE @moduleSummaryRowsAffectedCount INT = 0;
DECLARE @skillAnalyticsRowsAffectedCount INT = 0;


-- Activity Completion Update or Insert --
UPDATE Learner_Activity_Completion set Is_Complete = 1, Updated_On = GETUTCDATE(),Completed_On = GETUTCDATE()
		where Activity_Id = @activityId AND User_Id = @userId 

SELECT @activityCompletionRowsAffectedCount = @@ROWCOUNT

IF @activityCompletionRowsAffectedCount = 0
	BEGIN
		
		   INSERT INTO Learner_Activity_Completion (Activity_Id,User_Id,Is_Complete,Completion_Metadata,
		   Completed_On,Cumulative_Time_Spent,Updated_On)
		   VALUES (@activityId,@userId,1,'',GETUTCDATE(),0,GETUTCDATE());
		-- #End Activity Completion Insert --
	END

-- Learner module summary Update or Insert -- 
 UPDATE Learner_Module_Summary SET Updated_On = GETUTCDATE(), 
	   Completed_Activities = (Completed_Activities + 1) WHERE Module_Id = @moduleId AND User_Id = @userId

SELECT @moduleSummaryRowsAffectedCount = @@ROWCOUNT

IF @moduleSummaryRowsAffectedCount = 0
	BEGIN
		INSERT INTO Learner_Module_Summary (Module_Id,User_Id,Completed_Activities,Updated_On) VALUES 
	   (@moduleId,@userId,1,GETUTCDATE()) 
	END
-- #End Learner module summary check and Insert --



-- Learner_Skill_Analytics check and Insert --
CREATE TABLE #moduleRecord
(
	 moduleId INT,
	 skillId INT,
	 moduleType INT,
	 activityCount INT,
	 moduleState INT
)
INSERT INTO #moduleRecord
	Select Module_ID,Skill_ID,Module_Type,
	(Select count(distinct JSON_VALUE(Mapping_Meta_Data,'$.groupId')) from Module_Activities_Mapping where Module_Id = @moduleId),
	Module_State
	from Modules where Module_ID = @moduleId

DECLARE @moduleType INT = (Select top 1 moduleType from #moduleRecord);
DECLARE @skillId INT = (Select top 1 skillId from #moduleRecord);
DECLARE @activityCount INT = (Select top 1 activityCount from #moduleRecord);
DECLARE @Module_Status INT = (Select top 1 moduleState from #moduleRecord);
DECLARE @EsignatureType INT = 1 -- selfpacedModule 
IF(@moduleType = 1)
	BEGIN
	-- // Commenting this as part of DIS-7130
	---- # Learner_Skill_Analytics Update OR Insert --
	--	UPDATE Learner_Skill_Analytics SET Completed_Activities_Count = Completed_Activities_Count + 1,
	--	Completed_Activities_Percentage = (CAST(Completed_Activities_Count + 1  AS DECIMAL(18,2))/ @activityCount)*100,
	--	Updated_On = GETUTCDATE() 
	--	WHERE Skill_Id = @skillId AND User_Id = @userId

	--	SELECT @skillAnalyticsRowsAffectedCount = @@ROWCOUNT;
	--	IF @skillAnalyticsRowsAffectedCount = 0
	--		BEGIN
	--			INSERT INTO Learner_Skill_Analytics 
	--			(Skill_Id,User_Id,Completed_Activities_Count,Cumulative_Time_Spent,Completed_Activities_Percentage,Updated_On) values
	--			(@skillId,@userId,1,0,(CAST(1  AS DECIMAL(18,2))/@activityCount) * 100,GETUTCDATE())
	--		END
	---- #End Learner_Skill_Analytics check and Insert --

		-- Learner Module Completion --

		CREATE TABLE #completedActivities
		(
			activityId INT,
			groupId NVARCHAR(MAX)
		)

		CREATE TABLE #availableActivities
		(
			activityId INT,
			groupId NVARCHAR(MAX)
		)

		CREATE TABLE #completedMandatoryActivites
		(
			activityId INT,
			groupId NVARCHAR(MAX)
		)

		CREATE TABLE #mandatoryActivities
		(
		  activityId INT,
		  groupID NVARCHAR(MAX)
		)

		CREATE TABLE #eSignatureRequired
		(
		 moduleId INT,
		 userId INT,
		 isRequired BIT,
		 AuditId Uniqueidentifier
		)

		INSERT INTO #completedActivities
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Learner_Activity_Completion lac on maa.Activity_Id = lac.Activity_Id
			AND lac.User_Id = @userId
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId 

		INSERT INTO #completedMandatoryActivites
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Learner_Activity_Completion lac on maa.Activity_Id = lac.Activity_Id
			AND lac.User_Id = @userId
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId and a.Is_Mandatory = 1

		INSERT INTO #mandatoryActivities
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId and a.Is_Mandatory = 1

		INSERT INTO #availableActivities
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId
		
		INSERT INTO #eSignatureRequired
			SELECT EM.Entity_Id as moduleId,EL.Learner_Id AS userId,
			CASE WHEN EL.Learner_TimeStamp is  null THEN 1 ELSE 0 END AS isRequired,
			EL.ID AS AuditId
			FROM E_Signature_Entity_Mappings EM
			JOIN E_Signature_Audit_Logs EL on EL.E_Signature_Mapping_Id = EM.ID AND El.Signature_Id = EM.Signature_Id
			JOIN Modules M on EM.Entity_Id = M.Module_ID AND EM.Entity_Type = @EsignatureType AND M.Module_Type = @moduleType
			WHERE EM.Entity_Id = @moduleId  AND EL.Learner_Id = @userId


		DECLARE @completedActivitiesCount INT = (select count(distinct groupId) from #completedActivities);
		DECLARE @availableActivitiesCount INT  = (Select count(distinct groupId) from #availableActivities);
		DECLARE @mandatoryActivitiesCount INT  = (SELECT COUNT(DISTINCT groupId) FROM #mandatoryActivities);
		DECLARE @completedMandatoryActivitesCount INT = (SELECT COUNT(DISTINCT groupId) FROM #completedMandatoryActivites);
		DECLARE @isEsignature BIT = (SELECT ISNULL(isRequired,0) FROM #eSignatureRequired);

		-- IF ANY reopend occurs in any activity(quiz) we are clearing the e-signature 
		UPDATE  EA SET Learner_TimeStamp = NUll
		FROM E_Signature_Audit_Logs EA 
		JOIN #eSignatureRequired ACT on ACT.userId = EA.Learner_Id AND ACT.AuditId = EA.ID
		WHERE NOT (@MandatoryActivitiesCount <= @completedMandatoryActivitesCount)
		AND (@Module_Status = 2 OR @Module_Status = 4) -- 2 is Published and 4 is Re-Published 

		-- Some mandatory activities are incomplete --
		IF EXISTS (Select activityId from #mandatoryActivities WHERE NOT EXISTS(Select 1 from #completedMandatoryActivites 
		WHERE #completedMandatoryActivites.groupId = #mandatoryActivities.groupID))
			BEGIN
				UPDATE Module_Audiences SET Completion_Percentage = CAST((CAST(@completedMandatoryActivitesCount  AS DECIMAL(18,2))
				/ @mandatoryActivitiesCount) * 100 AS decimal(18,2)),Updated_On = GETUTCDATE() WHERE Module_ID = @moduleId AND User_Id = @userId
			END
		ELSE
			BEGIN

				-- Updating Time spent --
				UPDATE Module_Audiences SET Cumulative_Time_Spent = (
					SELECT CASE
					-- Similar to RecomputeSelfPacedModuleProgressWithCompletion SP
						WHEN SUM(DATEDIFF(SECOND, la.Start_Time, la.End_Time)) / 60 = 0 THEN 1
						ELSE SUM(DATEDIFF(SECOND, la.Start_Time, la.End_Time)) / 60
					END 
					from Module_Activities_Mapping maa
					JOIN Learner_Activity_Analytics la on maa.Activity_ID = la.Activity_Id
					AND la.User_Id = @userId where maa.Module_ID = @moduleId) ,Updated_On = GETUTCDATE()
						WHERE Module_ID = @moduleId AND User_Id = @userId


					-- All mandatory activities are completed and module not marked as completed --
				IF EXISTS(Select 1 from Module_Audiences WHERE Module_ID = @moduleId AND User_Id = @userId AND Is_Complete = 0)
					BEGIN
						UPDATE Module_Audiences SET Completion_Percentage = 
						CAST((CAST(@completedMandatoryActivitesCount AS DECIMAL(18,2))
						/ @mandatoryActivitiesCount * 100) AS decimal(18,2)),
						Is_Complete = IIF(@isEsignature = 1,0, 1), Completed_On = IIF(@isEsignature = 1,null, GETUTCDATE()),Updated_On = GETUTCDATE()
						WHERE Module_ID = @moduleId AND User_Id = @userId

						-- Updating completed module count in skill analytics --
						UPDATE Learner_Skill_Analytics SET Completed_Modules_Count = Completed_Modules_Count + 1,
						Completed_Modules_Percentage = (CAST(Completed_Modules_Count + 1   AS DECIMAL(18,2)) / (Select count(*) from Module_Audiences ma
						JOIN Modules m on ma.Module_ID = m.Module_ID
						JOIN Learner_Skill_Analytics lsa on m.Skill_ID = lsa.Skill_Id AND lsa.User_Id = @userId
						WHERE m.Skill_ID = @skillId
						AND ma.User_Id = @userId) *100),
						Updated_On = GETUTCDATE()
						WHERE Skill_Id = @skillId AND User_Id = @userId
					END
				ELSE
					BEGIN
						UPDATE Module_Audiences SET Completion_Percentage = 
						CAST((CAST(@completedMandatoryActivitesCount AS DECIMAL(18,2))
						/ @mandatoryActivitiesCount * 100) AS decimal(18,2)),Updated_On = GETUTCDATE()
						WHERE Module_ID = @moduleId AND User_Id = @userId

						UPDATE Learner_Skill_Analytics SET Completed_Modules_Count = Completed_Modules_Count + 1,
						Completed_Modules_Percentage = (CAST(Completed_Modules_Count + 1   AS DECIMAL(18,2)) / (Select count(*) from Module_Audiences ma
						JOIN Modules m on ma.Module_ID = m.Module_ID
						JOIN Learner_Skill_Analytics lsa on m.Skill_ID = lsa.Skill_Id AND lsa.User_Id = @userId
						WHERE m.Skill_ID = @skillId
						AND ma.User_Id = @userId) *100),
						Updated_On = GETUTCDATE()
						WHERE Skill_Id = @skillId AND User_Id = @userId
					END
			END
	END
END
GO
---- End of Script 4


/****** Object:  StoredProcedure [dbo].[CreateUsers]    Script Date: 20-02-2025 00:27:21 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[CreateUsers]
    @usersJson NVARCHAR(MAX),
    @dbPointer NVARCHAR(255),
    @isPermissionsUpdate BIT,
	@canMapSkillsToUsers BIT,
    @canUpdateSkillMapping BIT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
	    DECLARE @currentTime DATETIME = GETUTCDATE();
        DECLARE @invalidPasswordCount INT = 0;
        DECLARE @roleName NVARCHAR(5) = '';
        DECLARE @userProfileLink NVARCHAR(5) = '';
        DECLARE @tags NVARCHAR(5) = '';
        DECLARE @activeUserStatus INT = 1;
		DECLARE @permissionIdToDeleteJourney INT = 37;
		DECLARE @permissionIdToConfigAndSequenceJourney INT = 34;

        -- Create a table variable to hold JSON data
        DECLARE @UserTemp TABLE (
            UserName NVARCHAR(300),
            FirstName NVARCHAR(255),
            LastName NVARCHAR(255),
            CreatedBy INT,
            CreationSource NVARCHAR(255),
            ProfileHeadline NVARCHAR(255),
            ProfileDescription NVARCHAR(MAX),
            Password NVARCHAR(1000),
            SaltString NVARCHAR(500),
            MobileNumber NVARCHAR(300),
            UserContexts NVARCHAR(100),
            Email NVARCHAR(300),
            OrganizationalMetaDataFields NVARCHAR(MAX),
            ProductPermissions NVARCHAR(MAX)
        );

        -- Insert JSON data into the table variable
        INSERT INTO @UserTemp (UserName, FirstName, LastName, CreatedBy, CreationSource, 
                               ProfileHeadline, ProfileDescription, Password, SaltString, 
                               MobileNumber, UserContexts, Email, 
                               OrganizationalMetaDataFields, ProductPermissions)
        SELECT 
            UserName, FirstName, LastName, CreatedBy, CreationSource, 
            ProfileHeadline, ProfileDescription, Password, SaltString, 
            MobileNumber, UserContexts, Email, 
            OrganizationalMetaDataFields, ProductPermissions
        FROM OPENJSON(@usersJson)
        WITH (
            UserName NVARCHAR(300) '$.UserName',
            FirstName NVARCHAR(255) '$.FirstName',
            LastName NVARCHAR(255) '$.LastName',
            CreatedBy INT '$.Created_By',
            CreationSource NVARCHAR(255) '$.Creation_Source',
            ProfileHeadline NVARCHAR(255) '$.ProfileHeadline',
            ProfileDescription NVARCHAR(MAX) '$.ProfileDescription',
            Password NVARCHAR(1000) '$.Password',
            SaltString NVARCHAR(500) '$.SaltString',
            MobileNumber NVARCHAR(300) '$.mobileNumber',
            UserContexts NVARCHAR(100) '$.contexts',
            Email NVARCHAR(300) '$.Email',
            OrganizationalMetaDataFields NVARCHAR(MAX) '$.organizationalMetaDataFields' AS JSON,
            ProductPermissions NVARCHAR(MAX) '$.productPermissions' AS JSON
        );

        -- Insert into Users using the table variable
        INSERT INTO Users (User_Name, Display_Name, First_Name, Last_Name, User_Status, Organization_Identifier, 
                           Created_On, Updated_On, Created_By, Creation_Source, 
                           Profile_Headline, Profile_Description, Password, Salt_String, Mobile_Number, Email, User_Contexts, 
                           Invalid_Password_Count, Role_Name, User_Profile_Links, Tags)
        SELECT 
            LTRIM(RTRIM(UserName)),
            FirstName + ' ' + LastName,
            FirstName,
            LastName,
            @activeUserStatus,
            @dbPointer,
            @currentTime,
            @currentTime,
            CreatedBy,
            CreationSource,
            ISNULL(ProfileHeadline, ''),
            ISNULL(ProfileDescription, ''),
            ISNULL(Password, ''), 
            ISNULL(SaltString, ''),
            ISNULL(MobileNumber, ''),
            ISNULL(Email, ''),
            ISNULL(UserContexts, ''),
            @invalidPasswordCount,
            @roleName,
            @userProfileLink,
        	@tags
        FROM @UserTemp;

        -- Create an entry in user password history
        INSERT INTO User_Password_History (User_Id, Attribute_Updated, Updated_On)
        SELECT 
            u.User_Id, 
            'Password', 
            @currentTime
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        WHERE u.Password IS NOT NULL 
          AND u.Password <> '';


        DROP TABLE IF EXISTS #userAttributeChangesForCache;
        CREATE TABLE #userAttributeChangesForCache (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            FieldType NVARCHAR(100),
            FieldText NVARCHAR(MAX),
            UpdatedOn DATETIME
        );

        -- Insert User UDF details into User_Meta_Data
        INSERT INTO User_Meta_Data (User_Id, Field_Id, Field_Value, Updated_On)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            COALESCE(userMeta.FieldValue, '') AS FieldValue, 
            @currentTime AS Updated_On
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue'
            ) AS userMeta;


        -- Insert results into the temporary table for userAttributeChangesForCache when fieldText exists and differs
        INSERT INTO #userAttributeChangesForCache (User_Id, FieldId, InitialFieldValue, NewFieldValue, FieldType, FieldText, UpdatedOn)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            userMeta.FieldType,
            userMeta.FieldText,
            @currentTime AS UpdatedOn
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue',
                FieldText NVARCHAR(MAX) '$.fieldText',
                FieldType NVARCHAR(100) '$.fieldType'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta ON existingMeta.User_Id = u.User_Id 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE existingMeta.Field_Value != userMeta.FieldValue
            AND userMeta.FieldText IS NOT NULL 
            AND LEN(userMeta.FieldText) > 0;

        -- Update User Product Permissions
        IF @isPermissionsUpdate = 1
        BEGIN
            -- Insert new permissions
            INSERT INTO User_Product_Permissions (User_Id, User_Role_Permission_Id, Updated_On)
            SELECT 
                u.User_Id, 
                p.PermissionId, 
                @currentTime
            FROM Users u
            INNER JOIN @UserTemp t
                ON u.User_Name = t.UserName
            CROSS APPLY OPENJSON(t.ProductPermissions) 
                WITH (PermissionId INT '$.permissionId') AS p
            WHERE NOT EXISTS (
                SELECT 1 
                FROM Admin_User_Data_Access_Restrictions a 
                WHERE a.Admin_User_Id = u.User_Id
                AND (p.PermissionId = @permissionIdToDeleteJourney OR p.PermissionId = @permissionIdToConfigAndSequenceJourney)
            );
        END;

        -- Insert User Preferences
        INSERT INTO User_Preference (User_Id, User_Preference, Updated_On)
        SELECT 
            u.User_Id,
            '{"lastLoggedInMode": 0, "viewPreference": 0, "unEnrolledModulesCumulativeTimeSpent": 0, "autoAssignToNewSkills": ' 
            + CAST(@canMapSkillsToUsers AS NVARCHAR) + ' }',
            @currentTime
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName;


			SELECT 
                u.User_Id AS userId, 
                u.User_Name AS userName, 
                u.User_Contexts AS Contexts, 
                u.First_Name AS FirstName, 
                u.Last_Name AS LastName,
	            u.Salt_String AS SaltString,
                u.Password, 
                u.Display_Name AS UserFullName, 
                u.User_Status AS userStatus, 
                u.Mobile_Number AS mobileNumber,
	            u.Email AS email,
	            u.Organization_Identifier AS dbPointer,
	            u.Profile_Pic AS userImage,
	            ut.OrganizationalMetaDataFields,
                NULL AS UserAttributeChanges,
	            1 AS isUserCreationRequest,
	            1 AS notifyUser,
	            1 AS triggerWelcomeEmail,
                (
                    SELECT 
                        uac.*
                    FROM #userAttributeChangesForCache uac
                    WHERE uac.User_Id = u.User_Id
                    FOR JSON AUTO
                ) AS UserAttributeChangesForCache
            FROM Users u
            JOIN @UserTemp ut ON u.User_Name = ut.UserName
        COMMIT;
    END TRY
    BEGIN CATCH
        IF (@@TRANCOUNT > 0)
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
---- End of Script 5


/****** Object:  StoredProcedure [dbo].[UpdateUsers]    Script Date: 20-02-2025 11:32:48 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[UpdateUsers]
    @usersJson NVARCHAR(MAX),
    @isPermissionsUpdate BIT,
    @canMapSkillsToUsers BIT,
    @canUpdateSkillMapping BIT
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
	    DECLARE @currentTime DATETIME = GETUTCDATE();
		DECLARE @userLicenseUdfId INT;
        DECLARE @invalidPasswordCount INT = 0;
        DECLARE @roleName NVARCHAR(50) = '';
        DECLARE @activeUserStatus INT = 1;
        DECLARE @isCreatorEconomyEnabled BIT;
		DECLARE @permissionIdToDeleteJourney INT = 37;
		DECLARE @permissionIdToConfigAndSequenceJourney INT = 34;

		SELECT @userLicenseUdfId = 
                ISNULL(
                    JSON_VALUE(
                        JSON_QUERY(Setting_Value, '$.clientDefaults'),
                        '$.userLicenseConfig.userLicenceUdfId'
                    ), 
                    -1
                )
        FROM 
            Application_Settings
        WHERE 
            Setting_Id = 42;

	    -- Create a temporary table to track user status changes
        DECLARE @UpdatedUserStatus TABLE (User_Id INT, IsUserStatusChanged BIT);

        -- Create a temporary table to store parsed user data
        DECLARE @UserTemp TABLE (
            UserId INT,
            UserName NVARCHAR(300),
            FirstName NVARCHAR(255),
            LastName NVARCHAR(255),
            ProfileHeadline NVARCHAR(255),
            ProfileDescription NVARCHAR(MAX),
            Password NVARCHAR(1000),
            SaltString NVARCHAR(500),
            MobileNumber NVARCHAR(300),
            UserContexts NVARCHAR(100),
            Email NVARCHAR(300),
            OrganizationalMetaDataFields NVARCHAR(MAX),
            ProductPermissions NVARCHAR(MAX),
            IsPasswordUpdated BIT
        );

        INSERT INTO @UserTemp (UserId, UserName, FirstName, LastName, ProfileHeadline, ProfileDescription, Password, SaltString, MobileNumber, UserContexts, Email, OrganizationalMetaDataFields, ProductPermissions, IsPasswordUpdated)
        SELECT 
            UserId, LTRIM(RTRIM(UserName)), FirstName, LastName, ProfileHeadline, ProfileDescription, Password, SaltString, MobileNumber, UserContexts, Email, OrganizationalMetaDataFields, ProductPermissions, IsPasswordUpdated
        FROM OPENJSON(@usersJson)
        WITH (
            UserId INT '$.UserId',
            UserName NVARCHAR(300) '$.UserName',
            FirstName NVARCHAR(255) '$.FirstName',
            LastName NVARCHAR(255) '$.LastName',
            ProfileHeadline NVARCHAR(255) '$.ProfileHeadline',
            ProfileDescription NVARCHAR(MAX) '$.ProfileDescription',
            Password NVARCHAR(1000) '$.Password',
            SaltString NVARCHAR(500) '$.SaltString',
            MobileNumber NVARCHAR(300) '$.mobileNumber',
            UserContexts NVARCHAR(100) '$.contexts',
            Email NVARCHAR(300) '$.Email',
            OrganizationalMetaDataFields NVARCHAR(MAX) '$.organizationalMetaDataFields' AS JSON,
            ProductPermissions NVARCHAR(MAX) '$.productPermissions' AS JSON,
            IsPasswordUpdated BIT '$.IsPasswordUpdated'
        );

        -- Batch Update Users
        UPDATE u
        SET 
            u.Display_Name = COALESCE(NULLIF(COALESCE(t.FirstName, '') + ' ' + COALESCE(t.LastName, ''), ''), u.Display_Name),
            u.First_Name = COALESCE(NULLIF(t.FirstName, ''), u.First_Name),
            u.Last_Name = COALESCE(NULLIF(t.LastName, ''), u.Last_Name),
            u.User_Status = CASE WHEN u.User_Status = 4 THEN 1 ELSE u.User_Status END,
            u.Updated_On = @currentTime,
            u.Profile_Headline = COALESCE(NULLIF(t.ProfileHeadline, ''), u.Profile_Headline),
            u.Profile_Description = COALESCE(NULLIF(t.ProfileDescription, ''), u.Profile_Description),
            u.Password = COALESCE(NULLIF(t.Password, ''), u.Password),
            u.Salt_String = COALESCE(NULLIF(t.SaltString, ''), u.Salt_String),
            u.Email = COALESCE(NULLIF(t.Email, ''), u.Email),
            u.User_Contexts = COALESCE(NULLIF(t.UserContexts, ''), u.User_Contexts),
            u.Invalid_Password_Count = @invalidPasswordCount,
            u.Role_Name = COALESCE(NULLIF(@roleName, ''), u.Role_Name),
			u.Mobile_Number = COALESCE(NULLIF(t.MobileNumber, ''), u.Mobile_Number)
			OUTPUT inserted.User_Id, 
        CASE WHEN deleted.User_Status <> inserted.User_Status THEN 1 ELSE 0 END AS IsUserStatusChanged
        INTO @UpdatedUserStatus
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Id = t.UserId;

        -- Update password history if password is set and IsPasswordUpdated is true
        UPDATE UPH
        SET UPH.Updated_On = @currentTime
        FROM User_Password_History UPH
        INNER JOIN @UserTemp t
            ON UPH.User_Id = t.UserId
        WHERE UPH.Attribute_Updated = 'Password'
          AND t.IsPasswordUpdated = 1;

        DROP TABLE IF EXISTS #userAttributeChanges;
        DROP TABLE IF EXISTS #userAttributeChangesForCache;
        
        -- Create temporary tables to hold the results
        CREATE TABLE #userAttributeChanges (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            UpdatedOn DATETIME
        );

        CREATE TABLE #userAttributeChangesForCache (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            FieldType NVARCHAR(100),
            FieldText NVARCHAR(MAX),
            UpdatedOn DATETIME
        );

        -- Insert results into the temporary table for userAttributeChanges only when the field value is different
        INSERT INTO #userAttributeChanges (User_Id, FieldId, InitialFieldValue, NewFieldValue, UpdatedOn)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            @currentTime AS UpdatedOn
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta ON existingMeta.User_Id = u.User_Id 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE userMeta.FieldId != @userLicenseUdfId 
            AND existingMeta.Field_Value != userMeta.FieldValue;


        -- Insert results into the temporary table for userAttributeChangesForCache when fieldText exists and differs
        INSERT INTO #userAttributeChangesForCache (User_Id, FieldId, InitialFieldValue, NewFieldValue, FieldType, FieldText, UpdatedOn)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            userMeta.FieldType,
            userMeta.FieldText,
            @currentTime AS UpdatedOn
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue',
                FieldText NVARCHAR(MAX) '$.fieldText',
                FieldType NVARCHAR(100) '$.fieldType'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta ON existingMeta.User_Id = u.User_Id 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE userMeta.FieldId != @userLicenseUdfId
            AND existingMeta.Field_Value != userMeta.FieldValue
            AND userMeta.FieldText IS NOT NULL 
            AND LEN(userMeta.FieldText) > 0;

        WITH UserMetaDataCTE AS (
            SELECT 
                DISTINCT
                t.UserId,
                userMeta.FieldId, 
                COALESCE(userMeta.FieldValue, '') AS FieldValue, 
                @currentTime AS Updated_On
            FROM @UserTemp t
            CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
                WITH (
                    FieldId INT '$.fieldId',
                    FieldValue NVARCHAR(MAX) '$.fieldValue'
                ) AS userMeta
            WHERE userMeta.FieldId != @userLicenseUdfId
        )

        -- Update existing records
        UPDATE target
        SET 
            target.Field_Value = source.FieldValue, 
            target.Updated_On = source.Updated_On
        FROM User_Meta_Data target
        INNER JOIN UserMetaDataCTE source
            ON target.User_Id = source.UserId 
            AND target.Field_Id = source.FieldId
        WHERE target.Field_Value != source.FieldValue;


        -- Update User Product Permissions
        IF @isPermissionsUpdate = 1
        BEGIN
            DELETE FROM User_Product_Permissions 
            WHERE User_Id IN (SELECT UserId FROM @UserTemp);

            INSERT INTO User_Product_Permissions (User_Id, User_Role_Permission_Id, Updated_On)
            SELECT 
                t.UserId,
                p.PermissionId, 
                @currentTime
            FROM @UserTemp t
            CROSS APPLY OPENJSON(t.ProductPermissions) 
                WITH (PermissionId INT '$.permissionId') AS p
            WHERE NOT EXISTS (
                SELECT 1 
                FROM Admin_User_Data_Access_Restrictions a 
                WHERE a.Admin_User_Id = t.UserId
                AND (p.PermissionId = @permissionIdToDeleteJourney OR p.PermissionId = @permissionIdToConfigAndSequenceJourney)
            );
        END;

        UPDATE up
        SET 
            up.User_Preference = JSON_MODIFY(
                ISNULL(up.User_Preference, '{}'), 
                '$.autoAssignToNewSkills', 
                @canMapSkillsToUsers
            ),
            up.Updated_On = @currentTime
        FROM User_Preference up
        INNER JOIN @UserTemp t
            ON up.User_Id = t.UserId
        WHERE @canUpdateSkillMapping = 1;

    SELECT 
        u.User_Id AS userId, 
        u.User_Name AS userName, 
        u.User_Contexts AS Contexts, 
        u.First_Name AS FirstName, 
        u.Last_Name AS LastName, 
        u.Password, 
    	u.Salt_String AS SaltString,
        u.Display_Name AS UserFullName, 
        u.User_Status AS userStatus, 
        u.Mobile_Number AS mobileNumber,
    	u.Email AS email,
    	u.Organization_Identifier AS dbPointer,
    	u.Profile_Pic AS userImage,
    	ut.OrganizationalMetaDataFields,
    	1 AS notifyUser,
    	ISNULL(usrStatus.IsUserStatusChanged, 0) AS triggerWelcomeEmail,
    	    CASE 
            WHEN EXISTS (
                SELECT 1 
                FROM #userAttributeChanges uac
                WHERE uac.User_Id = u.User_Id
            ) 
            THEN 1 ELSE 0 
        END AS isUserAttributeChanged,
        (
            SELECT 
                ua.*
            FROM #userAttributeChanges ua
            WHERE ua.User_Id = u.User_Id
            FOR JSON AUTO
        ) AS UserAttributeChanges,
        (
            SELECT 
                uac.*
            FROM #userAttributeChangesForCache uac
            WHERE uac.User_Id = u.User_Id
            FOR JSON AUTO
        ) AS UserAttributeChangesForCache
    FROM Users u
    JOIN @UserTemp ut ON u.User_Id = ut.UserId
    LEFT JOIN @UpdatedUserStatus usrStatus 
        ON u.User_Id = usrStatus.User_Id


        COMMIT;
    END TRY
    BEGIN CATCH
        IF (@@TRANCOUNT > 0)
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
---- End of Script 6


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
	@isLearnerLevelReport BIT = 0,
	@skillIds NVARCHAR(MAX) = null,
	@isExternalApi bit = 0,
	@versionFilterNumbers NVARCHAR(MAX) = null,
	@fetchLatestVersions bit = 0,
	@fetchModuleAttributes bit = 0,
	@excludeTimeSpentColumn BIT = 0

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
--DROP TABLE IF EXISTS #tblModuleAudienceBatchMeta
-- DROP TABLE IF EXISTS #tblMaxModuleVersionIds
-- DROP TABLE IF EXISTS #tblModuleVersions

--NOTE: hardcoding this as 0 to disable DIS-22560 changes for 2025.1.1b release
SET @excludeTimeSpentColumn = 0

DECLARE @Query AS NVARCHAR(MAX) = null
DECLARE @iltDetailsQuery NVARCHAR(MAX) = null 
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = null 
DECLARE @batchDetailsQuery NVARCHAR(MAX)  = null
DECLARE @OrderByQuery AS NVARCHAR(MAX)  = null
DECLARE @moduleAudienceFilter NVARCHAR(MAX)  = null
DECLARE @timeZone VARCHAR(50)  = null
DECLARE @fullDayHours DECIMAL = null
DECLARE @dateType NVARCHAR(30) = null
DECLARE @moduleDetails NVARCHAR(MAX)  = null
DECLARE @timeSpentDetails NVARCHAR(MAX) = null

DECLARE @classroomSurveyCompletion BIT = null
SET @classroomSurveyCompletion =(SELECT 
									CAST(
											COALESCE(JSON_VALUE(Setting_Value, '$.classroomModuleConfig.completionOnlyOnSurveySubmission'), '0') 
											AS BIT
										)
									FROM Application_Settings 
									WHERE Setting_Id = 44)

DECLARE @ColumnEncrytpionEnabled BIT = null
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @isContentRetirementEnabled BIT = ISNULL((
	SELECT 
		1 
	FROM Application_Settings
	Where setting_id = 33 AND JSON_VALUE(setting_value, '$.webEntitlements.enableContentRetirementView') = CAST(1 AS BIT)
), 0)


DECLARE @isLXPEssentialsClient BIT = CASE 
	WHEN EXISTS (
        SELECT 1 
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42
        AND value = 'lxp'
    ) 
    THEN 1 
    ELSE 0 
END

DECLARE @isLXPClient BIT = CASE 
    WHEN EXISTS (
        SELECT 1 
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42
        AND value LIKE 'lxp%'
    ) 
    THEN 1 
    ELSE 0 
END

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

DECLARE @selfpaced_Module INT = 1,
		@Live_Module INT = 2,
		@Mooc_Module INT = 3,
		@Classroom_Module INT = 4;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)
DECLARE @displayTime BIT  = null
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX) = null
DECLARE @ModuleAttributes AS NVARCHAR(MAX) = null
DECLARE @applyDateFilterOn NVARCHAR(MAX)  = null
SET @applyDateFilterOn  = ''

DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX) = null
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX) = null
DECLARE @ManagerColumnName AS NVARCHAR(MAX) = null
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX) = null
DECLARE @ManagerTableColumns AS NVARCHAR(MAX) = null
DECLARE @SelectColumns NVARCHAR(MAX)  = null

DECLARE @enableSessionsForBatches BIT = null
DECLARE @externalTrainingEnabled BIT = null
DECLARE @displayProgramCategory BIT  = null
DECLARE @isClassroomModulesExists BIT = null;
DECLARE @isVersionEnabled BIT = null;
SET @displayProgramCategory = 0
SET @isClassroomModulesExists = 0;
SET @isVersionEnabled = 0;

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')
DECLARE @selfpacedModuleTerminology_1 VARCHAR(300) = (SELECT TOP 1 SingularForm FROM Terminology_View WHERE ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
DECLARE @liveModuleTerminology_1 VARCHAR(300) = (SELECT TOP 1 SingularForm FROM Terminology_View WHERE ItemIdentifier = 'term_live_module' and Language = 'en')
DECLARE @moocModuleTerminology_1 VARCHAR(300) = (SELECT TOP 1 SingularForm FROM Terminology_View WHERE ItemIdentifier = 'term_mooc_module' and Language = 'en')
DECLARE @classroomModuleTerminology_1 VARCHAR(300) = (SELECT TOP 1 SingularForm FROM Terminology_View WHERE ItemIdentifier = 'term_classroom_module' and Language = 'en')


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
declare @aliasModuleCost varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleCost','[Module Cost]')
declare @aliasIsRetired varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsRetired','[Retirement Status]')
declare @aliasVersionNumber varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'VersionNumber','[Version Number]')
declare @aliasSkillType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillType', '[' + @skillTerminology + ' Type]')

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1
SET @applyDateFilterOn = ''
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

DECLARE @ModuleAudiencesTable NVARCHAR(30) = null
SET @ModuleAudiencesTable =  'Module_Audiences'

IF(@moduleId is null and @moduleIds is null) AND ISNULL(@isReport, 0) = 0
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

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

IF @isReport = 1 OR @fetchModuleAttributes = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX) = null
IF @isLearnerLevelReport = 0
BEGIN
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B
END

DECLARE @TableColumns NVARCHAR(MAX) = null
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
Secondary_Tag NVARCHAR(1000),
IsRetired bit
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

CREATE TABLE #tblMaxModuleVersionIds
(
	moduleId INT
)

CREATE TABLE #tblModuleVersions
(
	versionNumber INT
)

IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.selfpacedModuleConfig.versionConfig') AS NVARCHAR(MAX)) FROM Application_settings WHERE Setting_Id = 44) IS NOT NULL
BEGIN
	SELECT 
		@isVersionEnabled = ISNULL(JSON_VALUE(Setting_Value,'$.selfpacedModuleConfig.versionConfig.isVersionEnabled'),CAST(0 AS BIT))
	FROM Application_Settings 
	WHERE Setting_Id = 44
END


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
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags,@skillIds

IF(@fetchLatestVersions = 1)
BEGIN
	INSERT INTO #tblMaxModuleVersionIds
	SELECT
		M.Module_Id AS moduleId
	FROM #tblFilteredModuleIds fmi
	INNER JOIN Modules M ON fmi.Module_Id = M.Module_ID
	INNER JOIN (
		SELECT
			MAX(Md.Version_Number) AS versionNumber,
			ISNULL(Md.Parent_Module_Id, Md.Module_Id) AS moduleId
		FROM Modules Md
		WHERE Md.Module_State IN (2, 4)
		GROUP BY ISNULL(Md.Parent_Module_Id, Md.Module_Id)
	) maxVersion ON (ISNULL(M.Parent_Module_Id, M.Module_Id) = maxVersion.moduleId) AND (maxVersion.versionNumber IS NULL OR M.Version_Number = maxVersion.versionNumber)
END

IF(@versionFilterNumbers IS NOT NULL)
BEGIN
	INSERT INTO #tblModuleVersions
	SELECT VALUE FROM STRING_SPLIT(@versionFilterNumbers,',')
END



CREATE TABLE #tblModuleAssesmentCount
(
	Module_Id INT,
	Assesment_Count INT
)

IF EXISTS (Select 1 from Modules m JOIN #tblFilteredModuleIds on m.Module_ID = #tblFilteredModuleIds.Module_Id 
WHERE m.Module_Type = 4) AND (ISNULL(@fetchIltDetails, 0) = 0 OR ISNULL(@isExternalApi, 0 ) = 1)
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

SET @moduleAudienceFilter =
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
        ' where '
        + IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','')
        + IIF(@inProgress is not null, '(Is_Complete = 0 and ((Completion_Percentage > 0 and  Completion_Percentage < 100) or started_on is not null)) and','')
        + IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0 and started_on is null) and','')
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

IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 1)
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	' + @moduleAudienceFilter + ' and mb.Batch_Status <> 1
	'
	EXEC(@Query)
END


IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 0)
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	' + @moduleAudienceFilter + ' and mb.Batch_Status <> 1
	'
	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT
		#tblUserBatches.User_Id,
		#tblUserBatches.Module_Id,
		batchId,
		Batch_Status
	FROM #tblUserBatches
	JOIN  ' + @ModuleAudiencesTable + ' ON  ' + @ModuleAudiencesTable + '.Module_ID = #tblUserBatches.Module_Id AND  ' + @ModuleAudiencesTable + '.User_Id = #tblUserBatches.User_Id
	CROSS APPLY 
	OPENJSON(Audience_Metadata,''$.additionalBatches'')
	WITH (
		batchId int ''$.batchId''
	)
	'
	EXEC(@Query)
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

IF @fetchAssesmentDetail = 1 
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


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Modules.Module_ID,
	(
		CASE 
                    WHEN Module_Type = 1 THEN @selfpacedModuleTerminology_1
                    WHEN Module_Type = 2 THEN @liveModuleTerminology_1
                    WHEN Module_Type = 4 THEN @classroomModuleTerminology_1
					WHEN Module_Type = 3 THEN @moocModuleTerminology_1
        END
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
	) as [Secondary_Tag],
    CASE 
            WHEN Modules.Is_Retired = 1 AND (DATEDIFF(SECOND,GETUTCDATE(), Modules.Removed_On) ) < 0 THEN 1 
            ELSE 0 
    END AS [IsRetired]
	from Modules
	inner join #tblFilteredModuleIds on Modules.Module_ID = #tblFilteredModuleIds.Module_Id
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

SET @moduleDetails = N''+ IIF(@fetchIltDetails = 1, ' CASE WHEN Modules.Module_Type = 4 THEN Batch_Start_Date ELSE Completion_Due_Date end as ', '
Completion_Due_Date as ')+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
'+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)') +
'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',
'

SET @timeSpentDetails = 
    CASE 
        WHEN ISNULL(@excludeTimeSpentColumn,0) = 0 
        THEN 
            N' case
                when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
                '+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
                    'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)')+
                'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
                else null end as ' + @aliasEstimatedDuration + ',
                case
                when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time))
                when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
                when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
                '+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4  then CONVERT(varchar(20),NULLIF(dbo.GetActualTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id),0))',
                    'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
                'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent)
                when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
                else null end as ' + @aliasTimeSpent + ','
        ELSE ''
    END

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
+ IIF( @isVersionEnabled = 1 AND ( @moduleType IS NULL OR @moduleType = @selfPaced_Module),'Modules.Version_Number as '+ @aliasVersionNumber + ', ' , ' ' ) +
+ ' (Select TOP 1 User_Name from Users where User_Id = Module_Author) as ' + @aliasModuleAuthorId + ', '
+ ' (
		SELECT TOP 1 Display_Name from Users
		WHERE User_Id = Module_Author
	)  as ' + @aliasModuleAuthorName + ', ' 
+IIF(ISNULL(@isReport,0) = 0,'Modules.Module_Cost as '+ @aliasModuleCost + ', ' , '') +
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
as '+ @aliasStartedOn + ',', IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) else Started_On end as ' + @aliasStartedOn + ',', '')) + '
' + IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 
' ' + @moduleDetails + '','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL AND ISNULL(@excludeTimeSpentColumn,0) = 0, 
' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),CAST((2 * Module_Est_Time) AS DECIMAL(18, 2))) 
 when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
 '+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4  then CONVERT(varchar(20),NULLIF(dbo.GetActualTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id),0))',
	'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
 'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent) 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
 else null end as ' + @aliasTimeSpent + ', ','')
 +IIF(ISNULL(@fetchModuleSpecificDetails,0) = 0 AND ISNULL(@fetchActivityAnalytics,0) = 0  AND @isMyPeopleReport = 1 AND ISNULL(@excludeTimeSpentColumn,0) = 0,''+@timeSpentDetails +'','')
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
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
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
	ELSE CAST(Completion_Percentage as decimal(5,2)) END) as ','CAST(Completion_Percentage as decimal(5,2)) as ')  + @aliasCompletionPercentage + ', ','') + '
	' + IIF(@isContentRetirementEnabled = 1 AND @fetchModuleSpecificDetails = 1 , IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.IsRetired as ', '(CASE WHEN #tblModuleDetails.IsRetired = 1 THEN ''Retired'' ELSE ''Active'' END) as ') + @aliasIsRetired + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Module_LessonId as ModuleLessonId, ','') + 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' Batch_Start_Date ','
Published_On ') + ' ELSE Published_On END as ' + @aliasPublishedOn + ', ' + '
' + IIF(@fetchCompletionDetails = 1, 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_End_Date
			ELSE NULL END',' Completed_On') + ' ELSE Completed_On END as ' + @aliasCompletedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, 

			IIF(ISNULL(@isReport,0) = 0,
							'Is_Complete as ',
								IIF(@fetchIltDetails = 1,
								'(
										CASE WHEN Modules.Module_Type = 4
											THEN
												CASE WHEN 
													iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND ('''+CAST(@classroomSurveyCompletion AS NVARCHAR) + ''' <> ''1'' OR (iltDetails.survey = ''NA'' OR iltDetails.survey = ''Submitted''))
												THEN ''Yes''
												ELSE ''No''
											END
										ELSE
											case when Is_Complete = 1 then ''Yes'' else ''No'' end 
											end
									) AS ',
								'case when Is_Complete = 1 then ''Yes'' else ''No'' end AS ' )) + @aliasIsComplete + ', ','') +' 
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId, ','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Programs.Program_Id as ProgramId, ','') + '
' + IIF(@journeyId IS NULL,' Program_Name as ' + @aliasProgramName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + '
Skill_Name as ' + @aliasSkillName  +
IIF((@isLXPClient = 1 AND ISNULL(@isReport,0) = 1),
    ', CASE  
        WHEN Programs.Program_type = 2 THEN
            CASE
                WHEN sums.Is_User_Self_Enrolled = 0 THEN ''' + 
                    CASE
                        WHEN @isLXPEssentialsClient = 1 THEN 'Company-assigned' 
                        ELSE 'Role based' 
                    END + '''
				WHEN sums.Is_User_Self_Enrolled = 1 AND sums.Meta_Data IS NOT NULL AND sums.Meta_Data <> ''''
					AND ISJSON(sums.Meta_Data) > 0 AND JSON_Value(sums.Meta_Data,''$.isCareerBased'') = CAST(1 as bit)
					THEN ''Career based'' -- CAREER BASED
                ELSE ''' + 
                    CASE 
                        WHEN @isLXPEssentialsClient = 1 THEN 'Self-assigned' 
                        ELSE 'Interest based' 
                    END + '''
            END
        ELSE ''-''
     END AS ' + @aliasSkillType , '') + '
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
' + IIF(((@isReport = 1 OR @fetchModuleAttributes = 1) AND @isLearnerLevelReport = 0 ) AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
' + IIF (@ManagerHeaderColumnName <> '', ',' + @ManagerHeaderColumnName , '') + '
' + IIF (@ManagerHeaderColumnUserName <> '', ',' + @ManagerHeaderColumnUserName , '')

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
	end as ILTModuleType,
	isSurveyAttended
	from
	Classroom_Module_Users where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id ' + IIF(@isClassroomModulesExists = 1 AND ISNULL(@isReport, 0) = 0, ' and Batch_Id = #tblUserBatches.Batch_Id', '') + '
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
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 3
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
	inner join #tblModuleAudienceBatchMeta on Module_Batches.Module_Id = #tblModuleAudienceBatchMeta.moduleId and Module_Batches.Batch_Id = #tblModuleAudienceBatchMeta.batchId and #tblModuleAudienceBatchMeta.userId =  ' + @ModuleAudiencesTable + '.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	#tblModuleAudienceBatchMeta.batchId = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Modules.Module_Id AS moduleId,
    COUNT( Users.User_Id) AS totalUserCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 1 AND  ' + @ModuleAudiencesTable + '.Completed_On IS NOT NULL THEN 1 ELSE 0 END) AS CompletedCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 0 AND ( ' + @ModuleAudiencesTable + '.Completion_Percentage > 0 OR (Modules.Module_Type = 1 AND  ' + @ModuleAudiencesTable + '.Started_On IS NOT NULL)) THEN 1 ELSE 0 END) AS InProgressCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 0 AND  ' + @ModuleAudiencesTable + '.Completion_Percentage = 0 AND (Modules.Module_Type <> 1 OR  ' + @ModuleAudiencesTable + '.Started_On IS NULL) THEN 1 ELSE 0 END) AS NotStartedCount
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join  ' + @ModuleAudiencesTable + ' on  ' + @ModuleAudiencesTable + '.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN  ' + @ModuleAudiencesTable + ' on  ' + @ModuleAudiencesTable + '.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on  ' + @ModuleAudiencesTable + '.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on  ' + @ModuleAudiencesTable + '.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	group by Modules.Module_id ';

if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@moduleDetailQuery)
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
		inner join Modules ON Modules.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID
		' + IIF(@fetchLatestVersions = 1 , ' INNER JOIN #tblMaxModuleVersionIds tmmvi ON tmmvi.moduleId = Modules.Module_Id ', ' ') +'
		' +  IIF(@versionFilterNumbers IS NOT NULL,' INNER JOIN #tblModuleVersions tmv ON tmv.versionNumber = Modules.Version_Number ', ' ') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.Module_Id = #tblFilteredModuleIds.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id', '') + '
		' + @moduleAudienceFilter + '
		order by Module_Type, '+@ModuleAudiencesTable+'.Module_Id,'+@ModuleAudiencesTable+'.User_Id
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
		' + IIF(@fetchLatestVersions = 1 , ' INNER JOIN #tblMaxModuleVersionIds tmmvi ON tmmvi.moduleId = Modules.Module_Id ', ' ') +'
		' +  IIF(@versionFilterNumbers IS NOT NULL,' INNER JOIN #tblModuleVersions tmv ON tmv.versionNumber = Modules.Version_Number ', ' ') + '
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
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + ' '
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
	' 	case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
			 ELSE AVG(UserScorePercentage) 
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
	',case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
		    ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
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
		REPLACE(@iltDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
		--+ REPLACE(@batchDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') --Commenting this for because #tblModuleAudienceBatchMeta will be executed later.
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


EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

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
				#tblFilteredModuleAndUserIds.User_Id,
				Manager_Type_Name as Manager_Type_Name,     
				User_Managers.Manager_Id as Manager_Id
				from #tblFilteredModuleAndUserIds
				left join User_Managers on #tblFilteredModuleAndUserIds.User_Id = User_Managers.User_Id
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
				#tblFilteredModuleAndUserIds.User_Id,
				case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
				User_Managers.Manager_Id as Manager_User_Id
				from #tblFilteredModuleAndUserIds
				left join User_Managers on #tblFilteredModuleAndUserIds.User_Id = User_Managers.User_Id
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

------Changeing Classroom_Module_Users View to this for better performance------------
	
		Select M.module_Id as moduleId,MA.User_Id as userId,audMeta.batchId as batchId
		INTO #tblModuleAudienceBatchMeta
		from Module_Audiences MA
		join Modules M ON M.Module_ID = MA.Module_ID
		JOIN #tblFilteredModuleAndUserIds on MA.Module_ID = #tblFilteredModuleAndUserIds.Module_Id AND MA.User_Id = #tblFilteredModuleAndUserIds.User_Id
		cross apply 
		( 
			select 
			JSON_VALUE(Audience_Metadata,'$.batchId') as batchId			
			union  
			select  
			batchId
			from OPENJSON(Audience_Metadata,'$.additionalBatches') 
			with 
			( 
				batchId int '$.batchId'
			) 
		)as audMeta 
		WHERE M.Module_Type = 4

--------------------------------

IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT mud.User_Id, u.User_Status 
	FROM #tblFilteredModuleAndUserIdsWithDuplicates mud
	INNER JOIN Users u ON mud.User_Id = u.User_Id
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
'LEFT OUTER join  ' + @ModuleAudiencesTable + ' on #tblFilteredModuleAndUserIds.User_Id =  ' + @ModuleAudiencesTable + '.User_Id  and #tblFilteredModuleAndUserIds.Module_ID =  ' + @ModuleAudiencesTable + '.Module_Id'
ELSE 
'INNER join  ' + @ModuleAudiencesTable + ' on #tblFilteredModuleAndUserIds.User_Id =  ' + @ModuleAudiencesTable + '.User_Id  and #tblFilteredModuleAndUserIds.Module_ID =  ' + @ModuleAudiencesTable + '.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@isClassroomModulesExists = 1 AND ISNULL(@isReport, 0) = 0, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.User_Id = #tblFilteredModuleAndUserIds.User_Id AND #tblUserBatches.Module_Id = #tblFilteredModuleAndUserIds.Module_Id AND #tblUserBatches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
' + IIF(ISNULL(@fetchIltDetails, 0) = 0, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1 OR @fetchModuleAttributes = 1, 'LEFT JOIN #tblModuleAttributes on  ' + @ModuleAudiencesTable + '.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@isLXPClient = 1 AND ISNULL(@isReport,0) = 1, 'LEFT JOIN Skill_Users_Mapping sums on sums.Skill_Id = Skills.Skill_Id AND sums.User_Id =  Users.User_Id AND sums.User_Context_Id = 2 ','')+ '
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
	'   case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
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
	', case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
			ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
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
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND  ' + @ModuleAudiencesTable + '.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end

IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	set @OrderByQuery = 'order by Modules.Module_Type, #tblFilteredModuleAndUserIds.Module_Id, #tblFilteredModuleAndUserIds.User_Id ' + ISNULL(@orderByType,'Asc') 
END
ELSE
BEGIN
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
END


EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)

END


GO
---- End of Script 7



IF NOT EXISTS (
    SELECT 
        1
    FROM sys.computed_columns
    WHERE object_id = OBJECT_ID('dbo.Learner_Activity_Analytics') AND name = 'Ccl_Completion_Status'
)
BEGIN
    ALTER TABLE dbo.Learner_Activity_Analytics
    ADD 
        Ccl_Completion_Status AS 
        (
            CASE 
                WHEN Meta_Data IS NOT NULL AND Meta_Data <> '' AND ISJSON(Meta_Data) > 0 
                    THEN JSON_VALUE(Meta_Data, '$.cmi.completion_status') 
                ELSE NULL 
            END 
        ) PERSISTED
END
GO

IF NOT EXISTS (
    SELECT 
        1
    FROM sys.computed_columns
    WHERE object_id = OBJECT_ID('dbo.Learner_Activity_Analytics') AND name = 'Ccl_Success_Status'
)
BEGIN
    ALTER TABLE dbo.Learner_Activity_Analytics
    ADD 
        Ccl_Success_Status AS 
        (
            CASE 
                WHEN Meta_Data IS NOT NULL AND Meta_Data <> '' AND ISJSON(Meta_Data) > 0 
                    THEN JSON_VALUE(Meta_Data, '$.cmi.success_status') 
                ELSE NULL 
            END 
        ) PERSISTED
END
GO

IF NOT EXISTS (
    SELECT 
        1
    FROM sys.computed_columns
    WHERE object_id = OBJECT_ID('dbo.Learner_Activity_Analytics') AND name = 'Ccl_Is_Meta_Data_Valid'
)
BEGIN
    ALTER TABLE dbo.Learner_Activity_Analytics
    ADD 
        Ccl_Is_Meta_Data_Valid AS 
        (
            CASE 
                WHEN Meta_Data IS NOT NULL AND Meta_Data <> '' AND ISJSON(Meta_Data) > 0
                    THEN 1 
                ELSE 0 
            END
        ) PERSISTED
END
GO

IF EXISTS (
    SELECT 1 
    FROM sys.indexes 
    WHERE object_id = OBJECT_ID('dbo.Learner_Activity_Analytics') 
    AND name = 'NclIndx_Learner_Activity_Analytics_Activity_Id_User_Id'
)
BEGIN 
    DROP INDEX NclIndx_Learner_Activity_Analytics_Activity_Id_User_Id ON Learner_Activity_Analytics;

    CREATE NONCLUSTERED INDEX [NclIndx_Learner_Activity_Analytics_Activity_Id_User_Id]
        ON [dbo].[Learner_Activity_Analytics]([Activity_Id] ASC, [User_Id] ASC)
        INCLUDE([End_Time], [Meta_Data], [Start_Time], [Ccl_Is_Meta_Data_Valid], [Ccl_Completion_Status], [Ccl_Success_Status]);
END
GO
---- End of Script 8


IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'sgn-in')
BEGIN
	PRINT N'Indian Sign Language as a new language ADDED on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('sgn-in', N'Indian Sign Language')
END
ELSE
	PRINT N'Indian Sign Language ALREADY ADDED as a language on Disprz'
GO
---- End of Script 9


ALTER TABLE Skill_Users_Mapping
ADD CONSTRAINT UQ_skill_users_mapping_combination
UNIQUE (Skill_Id, User_Id, User_Context_Id, Skill_User_Role_Name);

GO;
---- End of Script 10


UPDATE Application_Settings
SET Setting_Value =  JSON_MODIFY(Setting_Value, '$.myPeopleAnalytics', JSON_QUERY('{"isOverallDashboardEnabled": false}')),
    Updated_On = GETUTCDATE()
WHERE Setting_Id = 42;

GO;
---- End of Script 11
