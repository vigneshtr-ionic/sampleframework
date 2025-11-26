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

    -- Handle special ordering for quiz results and scores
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

    -- Create temporary tables for processing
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

    -- Build UDF summary columns dynamically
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

    -- Get module ID and determine if it's SCORM content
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

    -- Determine if user filtering is applied
    DECLARE @isUserFilterApplied BIT = 0;
    IF(@udfFilterJson IS NOT NULL OR  @firstName IS NOT NULL OR @lastName IS NOT NULL OR @userName IS NOT NULL OR @email IS NOT NULL OR @userStatus IS NOT NULL OR @searchText IS NOT NULL)
    BEGIN
        SET @isUserFilterApplied = 1;
    END

    -- Filter users based on encryption settings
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
        
    -- If no user filters applied and no users found, get all module audiences
    IF(0 = (SELECT COUNT(1) FROM #tblFilteredUserIds) AND @isUserFilterApplied = 0)
    BEGIN
        INSERT INTO #tblFilteredUserIds
            SELECT User_Id FROM Module_Audiences WHERE Module_Id = @moduleId
    END

    -- Dynamic query building for pagination and ordering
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

    -- Populate module user IDs based on batch filtering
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

        -- Get users based on specific batch IDs using normalized structure
        INSERT INTO #tblModuleUserIds
            SELECT DISTINCT mam.User_Id
            FROM Module_Audience_Metadata mam
            INNER JOIN #tblInputBatchIds tb 
                ON mam.Batch_Id = tb.batchId
            INNER JOIN #tblFilteredUserIds tu 
                ON mam.User_Id = tu.User_Id
            WHERE mam.Module_Id = @moduleId
                AND mam.Batch_Id IS NOT NULL  -- Ensure batch association exists
    END

    -- Get activity-user associations for analytics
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
        
    -- Extract SCORM completion details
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

    -- Extract question interaction data for quiz results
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
            -- Special condition for DelhiveryV2 database
            (DB_NAME() != 'Skilltron_DelhiveryV2' OR JSON_VALUE(IIF(ISJSON(value) > 0, value, '{}') ,'$.id') like '%_0_0')
    ) AS Res
    GROUP BY
        User_Id,
        ActivitY_ID

    -- Build dynamic column and query strings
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
                    -- Get completion date from either completion table or SCORM data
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
                    -- Determine completion status based on content type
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
                -- Format scores as fraction or single value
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

    -- Get total count for reports or completion status filtering
    IF @isReport = 1 OR @completionStatus IS NOT NULL
    BEGIN
        SET @countQuery = 'SELECT @totalCount = COUNT(1)'+ @FromQuery + @whereQuery;
        EXEC sp_Executesql @CountQuery, N'@totalCount INT OUTPUT', @totalCount OUTPUT
    END

    DECLARE @Query NVARCHAR(MAX)= 'SELECT '+@ColumnQuery + @FromQuery + @whereQuery + @orderQuery;
    EXEC(@Query)
END
GO
