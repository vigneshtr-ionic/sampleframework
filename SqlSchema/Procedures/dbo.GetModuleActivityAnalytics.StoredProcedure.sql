/****** Object:  StoredProcedure [dbo].[GetModuleActivityAnalytics1]    Script Date: 12-11-2025 16:22:33 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetModuleActivityAnalytics]
(
    @moduleId INT,
    @userId INT,
    @timezoneOffsetInMins INT = 0,
    @contentLanguagesJson NVARCHAR(MAX) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    
	--DROP TABLE IF EXISTS #tblActivityScore
    --DROP TABLE IF EXISTS #tblActityGroup
    --DROP TABLE IF EXISTS #tblFilterActivityGroup
    --DROP TABLE IF EXISTS #tblLanguageMappings
    --DROP TABLE IF EXISTS #tblAllowedUserIds

    DECLARE @ColumnEncrytpionEnabled BIT = CAST(JSON_VALUE((SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = 41),'$.piiDataEncyrpted') AS BIT)
    DECLARE @isNewTimeSpentReportEnabled BIT = CAST(ISNULL(JSON_VALUE((SELECT Setting_value FROM Application_Settings WHERE Setting_Id = 44),'$.selfpacedModuleConfig.isNewTimeSpentReportEnabled'),0) AS BIT)
    DECLARE @hasAdminRestrictions BIT = CASE WHEN EXISTS(SELECT 1 FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id = @userId) THEN 1 ELSE 0 END

    CREATE TABLE #tblAllowedUserIds (User_Id INT)

    -- Populate the temp table once if admin restrictions exist
    IF @hasAdminRestrictions = 1
    BEGIN
        INSERT INTO #tblAllowedUserIds (User_Id)
        SELECT User_Id FROM GetAllowedUserIdsForAdminAccess(@userId)
    END

    -- Build UDF columns
	DECLARE @UdfSummaryColumnNames NVARCHAR(MAX) = N'';

	SELECT 
	    @UdfSummaryColumnNames = 
	        ISNULL(@UdfSummaryColumnNames + N',', N'') +
	        CASE 
	            WHEN Field_Type = 'String' 
	                THEN N'udf.Field_Value_' + CAST(Field_ID AS NVARCHAR(10))
	            ELSE 
	                N'udf.List_Item_Value_' + CAST(Field_ID AS NVARCHAR(10))
	        END + N' AS ' + QUOTENAME(ISNULL(Field_Name, 'Field_' + CAST(Field_ID AS NVARCHAR(10))))
	FROM Organisation_Meta_Data_Definitions
	ORDER BY Field_ID;

      -- Create temp tables
    CREATE TABLE #tblActivityScore
    (
        User_Id INT,
        Activity_Id INT,
        Activity_Score NVARCHAR(50),
        Activity_Result NVARCHAR(50)
    )

    CREATE TABLE #tblActityGroup
    (
        User_Id INT,
        Activity_Id INT,
        groupId NVARCHAR(50),
        languageCode NVARCHAR(50),
        status NVARCHAR(50),
        priority INT,
        completedOn DATETIME
    )

    CREATE TABLE #tblFilterActivityGroup
    (
        User_Id INT,
        groupId NVARCHAR(50),
        activityStatus NVARCHAR(50),
        Activity_Id INT,
        languageCode NVARCHAR(50)
    )

    -- Language mappings temp table
    CREATE TABLE #tblLanguageMappings (langCode NVARCHAR(50), displayName NVARCHAR(100))
    
    IF @contentLanguagesJson IS NOT NULL AND @contentLanguagesJson != ''
    BEGIN
        INSERT INTO #tblLanguageMappings (langCode, displayName)
        SELECT LOWER(JSON_VALUE(value, '$.lang')), JSON_VALUE(value, '$.display')
        FROM OPENJSON(@contentLanguagesJson)
    END

    -- Use direct Module_Audiences instead of temp table filtering
    INSERT INTO #tblActivityScore
    SELECT ma.User_Id,
           mam.Activity_Id,
           CASE WHEN lac.Activity_Score > 0 THEN lac.Activity_Score ELSE 0 END,
           IIF(a.Activity_Type_ID = 2, NULL, lac.Activity_Result) 
    FROM Module_Audiences ma
    JOIN Module_Activities_Mapping mam ON ma.Module_Id = mam.Module_Id 
    JOIN Activities a ON a.Activity_ID = mam.Activity_ID
    JOIN Learner_Activity_Completion lac ON lac.Activity_ID = mam.Activity_ID AND ma.User_Id = lac.User_Id
    WHERE (lac.Activity_Score IS NOT NULL OR lac.Activity_Result IS NOT NULL) 
      AND ma.Module_ID = @moduleId
      AND (@hasAdminRestrictions = 0 OR ma.User_Id IN (SELECT User_Id FROM #tblAllowedUserIds))

    DECLARE @includeScoreColumn AS BIT = 0
    DECLARE @includeResultColumn AS BIT = 0
    
    IF EXISTS(SELECT 1 FROM #tblActivityScore WHERE Activity_Result IS NOT NULL)
        SET @includeResultColumn = 1
    
    IF EXISTS(SELECT 1 FROM #tblActivityScore WHERE Activity_Score IS NOT NULL)
        SET @includeScoreColumn = 1

    -- Populate activity groups using direct Module_Audiences
    INSERT INTO #tblActityGroup
    SELECT ma.User_Id, mam.Activity_Id,
           JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId') AS groupId,
           CASE 
               WHEN lac.User_Id IS NOT NULL THEN JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage')
               WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage')
               ELSE NULL 
           END AS languageCode,
           CASE 
               WHEN lac.User_Id IS NOT NULL THEN 'Completed'
               WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN 'In-Progress'
               ELSE 'Not Started' 
           END AS status,
           CASE
               WHEN lac.User_Id IS NOT NULL THEN 1
               WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN 2
               ELSE 3 
           END AS priority,
           lac.Completed_On
    FROM Module_Audiences ma
    JOIN Module_Activities_Mapping mam ON ma.Module_ID = mam.Module_ID
    LEFT JOIN Learner_Activity_Completion lac ON mam.Activity_ID = lac.Activity_Id AND ma.User_Id = lac.User_Id
    LEFT JOIN Learner_Activity_Analytics laa ON mam.Activity_ID = laa.Activity_Id AND ma.User_Id = laa.User_Id AND lac.User_Id IS NULL
    WHERE ma.Module_ID = @moduleId
      AND (@hasAdminRestrictions = 0 OR ma.User_Id IN (SELECT User_Id FROM #tblAllowedUserIds))
    ORDER BY ma.User_Id

    -- Populate filtered activity groups
    INSERT INTO #tblFilterActivityGroup
    SELECT User_Id, groupId,
           (SELECT TOP 1 status FROM #tblActityGroup WHERE User_Id = ta.User_Id AND groupId = ta.groupId ORDER BY priority) AS activityStatus,
           (SELECT TOP 1 Activity_Id FROM #tblActityGroup WHERE User_Id = ta.User_Id AND groupId = ta.groupId ORDER BY priority, completedOn) AS Activity_Id,
           (SELECT TOP 1 languageCode FROM #tblActityGroup WHERE User_Id = ta.User_Id AND groupId = ta.groupId ORDER BY priority, completedOn) AS languageCode
    FROM #tblActityGroup ta
    GROUP BY User_Id, groupId

    -- CTE definitions and core SELECT columns
    DECLARE @CTEAndCoreColumns AS NVARCHAR(MAX) = N'
    WITH cteAllowedDurationForActivity AS(
        SELECT Activity_Id, allowedDuration
        FROM Activities
        CROSS APPLY OPENJSON(Activity_Meta_Information, ''$'') 
        WITH (allowedDuration INT ''$.allowedDuration'')
        WHERE Activity_Type_Id = 3 AND Activity_Meta_Information != ''''
    )
    SELECT 
        u.Display_Name AS [User Name],
        u.User_Name AS [User Id],
        a.Activity_Name AS [Activity Name],
        CASE 
            WHEN u.User_Status = 1 THEN ''Active'' 
            WHEN u.User_Status = 2 THEN ''Inactive'' 
            WHEN u.User_Status = 3 THEN ''Locked'' 
            ELSE ''Active'' 
        END AS [User Status],
        CASE a.Activity_Type_ID
            WHEN 1 THEN ''Document''
            WHEN 2 THEN ''Video''
            WHEN 3 THEN ''Assessment''
            WHEN 4 THEN ''SCORM''
            WHEN 5 THEN ''Survey''
            WHEN 6 THEN ''Webinar''
            WHEN 7 THEN ''Assignment''
            WHEN 8 THEN ''Classroom''
            WHEN 9 THEN ''Podcast''
            WHEN 10 THEN ''Presentation''
            WHEN 11 THEN ''Interactive Video''
            WHEN 12 THEN ''Live Stream''
            WHEN 13 THEN ''New Quiz''
            ELSE ''Unknown''
        END AS [Activity Type],
        fag.activityStatus AS [Completion Status],'

    DECLARE @DateAndDurationColumns NVARCHAR(MAX) = N'
            DATEADD(MINUTE, (' + CAST(@timezoneOffsetInMins AS NVARCHAR(10)) + ' * -1), lac.Completed_On)
                AS [Completed On],
            
            CAST(a.Estimated_Duration / 60.0 AS DECIMAL(18,2))
                AS [Activity Duration (Mins)],';


    -- Time spent calculation based on settings
    DECLARE @TimeSpentCalculation AS NVARCHAR(MAX)
    
    IF @isNewTimeSpentReportEnabled = 1
    BEGIN
        SET @TimeSpentCalculation = N'
        ISNULL((SELECT CAST(
            CASE 
                WHEN a.Activity_Type_Id = 3 AND ISNULL(cte.allowedDuration, -1) != -1
                    THEN dbo.MinOfTwo(
                        cte.allowedDuration * 60.0,
                        dbo.MinOfTwo(
                            SUM(CASE WHEN lac2.Is_Complete = 1 AND laa3.start_time > lac2.Completed_On THEN 0 ELSE ISNULL(laa3.Time_Spent, 0) * 60.0 END), 
                            (2 * a.Estimated_Duration)
                        )
                    ) / 60.0
                ELSE 
                    SUM(CASE WHEN lac2.Is_Complete = 1 AND laa3.start_time > lac2.Completed_On THEN 0 ELSE ISNULL(laa3.Time_Spent, 0) * 60.0 END) / 60.0 
            END AS DECIMAL(18,2)) 
         FROM Learner_Activity_Analytics laa3
         LEFT JOIN Learner_Activity_Completion lac2 ON lac2.Activity_Id = mam.Activity_Id AND lac2.User_Id = ma.User_Id
         WHERE laa3.Activity_Id = mam.Activity_Id AND laa3.User_Id = ma.User_Id
        ), 0) AS [Time Spent (Mins)],'
    END
    ELSE
    BEGIN
        SET @TimeSpentCalculation = N'
        ISNULL((SELECT CAST(
            CASE 
                WHEN a.Activity_Type_Id = 3 AND ISNULL(cte.allowedDuration, -1) != -1
                    THEN dbo.MinOfTwo(
                        cte.allowedDuration * 60.0,
                        dbo.MinOfTwo(
                            SUM(DATEDIFF(second, laa3.start_time, laa3.end_time)), 
                            (2 * a.Estimated_Duration)
                        )
                    ) / 60.0
                ELSE 
                    dbo.MinOfTwo(
                        SUM(DATEDIFF(second, laa3.start_time, laa3.end_time)), 
                        (2 * a.Estimated_Duration)
                    ) / 60.0
            END AS DECIMAL(18,2)) 
         FROM Learner_Activity_Analytics laa3
         WHERE laa3.Activity_Id = mam.Activity_Id AND laa3.User_Id = ma.User_Id
        ), 0) AS [Time Spent (Mins)],'
    END

    -- Language mapping column
    DECLARE @LanguageColumn AS NVARCHAR(MAX) = N'
        CASE 
            WHEN fag.languageCode IS NOT NULL 
                 AND EXISTS(SELECT 1 FROM #tblLanguageMappings WHERE langCode = LOWER(fag.languageCode))
                THEN (SELECT displayName FROM #tblLanguageMappings WHERE langCode = LOWER(fag.languageCode))
            WHEN fag.languageCode IS NOT NULL THEN ''''
            ELSE ''''
        END AS [Language]'

    -- Assessment score and result columns (conditional)
    DECLARE @AssessmentColumns AS NVARCHAR(MAX) = N''
    IF @includeScoreColumn = 1
    BEGIN
        SET @AssessmentColumns = @AssessmentColumns + N',
        CASE 
            WHEN tas.Activity_Score IS NOT NULL AND tas.Activity_Score != '''' 
                THEN CAST(CAST(tas.Activity_Score AS FLOAT) AS VARCHAR(50)) + ''%''
            ELSE tas.Activity_Score
        END AS [Assessment Score Percentage]'
    END
    
    IF @includeResultColumn = 1
    BEGIN
        SET @AssessmentColumns = @AssessmentColumns + N',
        tas.Activity_Result AS [Assessment Result]'
    END


    -- FROM clause and JOINs
    DECLARE @FromClauseAndJoins AS NVARCHAR(MAX) = N'
    FROM Module_Audiences ma
    JOIN Users u ON ma.User_Id = u.User_Id
    JOIN Module_Activities_Mapping mam ON ma.Module_ID = mam.Module_ID
    JOIN #tblFilterActivityGroup fag ON fag.User_Id = ma.User_Id AND fag.Activity_Id = mam.Activity_Id
    JOIN Activities a ON a.Activity_ID = mam.Activity_ID
    LEFT JOIN Learner_Activity_Completion lac ON lac.Activity_ID = mam.Activity_ID AND lac.User_Id = u.User_Id
    LEFT JOIN #tblActivityScore tas ON tas.Activity_ID = mam.Activity_ID AND tas.User_Id = u.User_Id
    LEFT JOIN UDF_Summary udf ON u.User_Id = udf.User_Id
    LEFT JOIN cteAllowedDurationForActivity cte ON cte.Activity_Id = mam.Activity_Id'

    -- WHERE clause without Activity_Type_ID filter
    DECLARE @WhereAndOrderBy AS NVARCHAR(MAX) = N'
    WHERE ma.Module_ID = ' + CAST(@moduleId AS NVARCHAR(10)) + '
      AND (' + CAST(@hasAdminRestrictions AS NVARCHAR(1)) + ' = 0 
           OR ma.User_Id IN (SELECT User_Id FROM #tblAllowedUserIds))
    ORDER BY ' + IIF(@ColumnEncrytpionEnabled = 1, '', 'u.Display_Name,') + ' a.Activity_Name'

    -- Combine all parts into final query
    DECLARE @FinalQuery AS NVARCHAR(MAX) = @CTEAndCoreColumns + @DateAndDurationColumns + @TimeSpentCalculation + @LanguageColumn + @AssessmentColumns + @UdfSummaryColumnNames + @FromClauseAndJoins + @WhereAndOrderBy

    EXEC sp_executesql @FinalQuery
END