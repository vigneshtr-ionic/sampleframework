

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.CheckIfUserPartOfCohort(@userId INT, @udfJson NVARCHAR(MAX))         
RETURNS BIT          
AS          
BEGIN   

    DECLARE @tblUdfs TABLE (
        Field_Id INT,
        List_Item_Id INT
    )

    INSERT INTO @tblUdfs
    SELECT 
        Field_Id,
        List_Item_Id
    FROM OPENJSON(@udfJson)
    WITH 
    (   
        Field_Id INT '$.fieldId',  
        List_Item_Id INT '$.listItemId'
    )

    DECLARE @uniqueFieldIdsCount INT = (SELECT COUNT(DISTINCT Field_Id) FROM @tblUdfs);

	RETURN (
        CASE 
            WHEN 
                EXISTS (
                    SELECT 
                        1
                    FROM @tblUdfs AS udfs
                    INNER JOIN Organisation_Meta_Data_Definitions AS omdd
                        ON omdd.Field_ID = udfs.Field_Id AND omdd.Field_Type = 'List'
                    INNER JOIN User_Meta_Data AS umd 
                        ON umd.Field_Id = udfs.Field_Id AND TRY_CAST(umd.Field_Value as INT) IS NOT NULL AND umd.Field_Value = udfs.List_Item_Id
                    WHERE umd.User_Id = @userId
                    HAVING (STRING_AGG(concat(cast(udfs.Field_Id as nvarchar(50)), ':', cast(udfs.List_Item_Id as nvarchar(50))), '#') within group (order by udfs.Field_Id, udfs.List_Item_Id)) =
                        (STRING_AGG(concat(cast(umd.Field_Id as nvarchar(50)), ':', cast(umd.Field_Value as nvarchar(50))), '#') within group (order by udfs.Field_Id, udfs.List_Item_Id))
                        AND (Count(DISTINCT udfs.Field_Id) = @uniqueFieldIdsCount)
            )
            THEN 1
            ELSE 0
        END
    );

END
GO
---- End of Script 1


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetContentCollectionDetails]
    @contentCollectionIds NVARCHAR(MAX) = NULL,
	@userIds NVARCHAR(MAX) = NULL
AS
BEGIN

    -- DROP TABLE IF EXISTS #tblFilteredUserIds
    -- DROP TABLE IF EXISTS #tblContentCollectionUsers

	DECLARE @JOURNEY_TYPE__CONTENT_COLLECTION INT = 3;

	DECLARE @UDF_ENTITY_TYPE__CONTENT_COLLECTION INT = 5;

	DECLARE @CONTENT_COLLECTION__AUDIENCE_TYPE__ALL INT = 1;
	DECLARE @CONTENT_COLLECTION__AUDIENCE_TYPE__SELECTED_UDF INT = 2;

	DECLARE @JOURNEY_LEARNINGTYPE__MODULE INT = 1;
	DECLARE @JOURNEY_LEARNINGTYPE__ARTIFACT INT = 2;

	DECLARE @APPLICATION_SETTINGS__CONFIGURATION_FOR_MODULES INT = 44;


    DECLARE @contentCollectionIdsCount INT = (SELECT COUNT(1) FROM OPENJSON(@contentCollectionIds));
    DECLARE @userIdsCount INT = (SELECT COUNT(1) FROM OPENJSON(@userIds));

    DECLARE @applyContentCollectionIdsFilter BIT = IIF(@contentCollectionIdsCount > 0, 1, 0);
    DECLARE @applyUserIdsFilter BIT =  IIF(@userIdsCount > 0, 1, 0);  
    DECLARE @applyINJoin BIT = IIF(@userIdsCount <= 50 ,1, 0);

    CREATE TABLE #tblFilteredUserIds
    (
        User_Id INT
    )

    INSERT INTO #tblFilteredUserIds
    SELECT [value]
    FROM OPENJSON(@userIds)

    DECLARE @isArtifactEnabled BIT = ISNULL((
        SELECT
            1
        FROM Application_Settings 
        WHERE 
            Setting_Id = @APPLICATION_SETTINGS__CONFIGURATION_FOR_MODULES AND 
            JSON_VALUE(Setting_Value, ISNULL('$.artifactModuleConfig.enabled', '{}')) =  CAST (1 AS BIT)
    ),0);


    CREATE TABLE #tblContentCollectionUsers
    (
        Content_Collection_Id INT,
        User_Id INT
    )

    CREATE CLUSTERED INDEX collectionIdx ON #tblContentCollectionUsers ([Content_Collection_Id], [User_Id])


    DECLARE @ContentCollectionUsersQuery NVARCHAR(MAX) = '';

    DECLARE @ContentCollectionUsersGeneratorQuery NVARCHAR(MAX) = N'    
        SELECT 
            @ContentCollectionUsersQuery = 
                IIF(ISNULL(@ContentCollectionUsersQuery, '''') = '''', '''', @ContentCollectionUsersQuery +'' UNION ALL '') + 
                ''
                SELECT 
                    '' + CAST(lj.Journey_Id AS VARCHAR(MAX))+'' AS Content_Collection_Id, 
                US.User_Id AS User_Id 
                FROM UDF_Summary AS US
                '+ IIF(@applyUserIdsFilter = 1, 
                    'INNER JOIN #tblFilteredUserIds AS tfui
                        ON tfui.User_ID = US.User_Id',
                    '')
                +'
                WHERE
                    '' + IIF(STRING_AGG(CAST(Udf_Json.fieldId AS VARCHAR(MAX)), '','') IS NULL, 
                                '' 1 <> 1 '', 
                                STRING_AGG
                                (
                                    '' Field_Value_''+CAST(Udf_Json.fieldId AS VARCHAR(MAX))+'' IN (''+Udf_Json.listItemIds+'') ''
                                    , '' AND ''
                                ))
                            +''
                    ''
        FROM Learner_Journeys lj 
        '+IIF(@applyContentCollectionIdsFilter = 1, 
            'INNER JOIN OPENJSON('''+@contentCollectionIds+''') AS cci 
                ON cci.[value] = lj.Journey_Id
            ', 
            ''
        )+'
        OUTER APPLY
        (
            SELECT 
                Field_Id AS fieldId, 
                STRING_AGG(List_Item_Id, '','') AS listItemIds
            FROM Entity_User_Defined_Field_Associations
            WHERE context_Id = lj.Journey_Id AND context_Type = '+ CAST(@UDF_ENTITY_TYPE__CONTENT_COLLECTION AS NVARCHAR(MAX)) +' 
            GROUP BY Field_Id	
        ) Udf_Json
        WHERE lj.Journey_Type = '+ CAST(@JOURNEY_TYPE__CONTENT_COLLECTION AS NVARCHAR(MAX)) +' AND 
            lj.Journey_MetaData IS NOT NULL AND ISJSON(lj.Journey_MetaData) > 0 AND 
            JSON_VALUE(lj.Journey_MetaData, ''$.audienceType'') = '+ CAST(@CONTENT_COLLECTION__AUDIENCE_TYPE__SELECTED_UDF AS NVARCHAR(MAX)) +'
        GROUP BY lj.Journey_Id
    ';
    
    -- PRINT(@ContentCollectionUsersGeneratorQuery)
    EXEC sp_executesql @ContentCollectionUsersGeneratorQuery, N'@ContentCollectionUsersQuery NVARCHAR(MAX) OUTPUT', @ContentCollectionUsersQuery OUTPUT;

    IF ISNULL(@ContentCollectionUsersQuery, '') <> ''
    BEGIN
        SET @ContentCollectionUsersQuery = CONCAT('INSERT INTO #tblContentCollectionUsers', @ContentCollectionUsersQuery)
    END

    -- PRINT(@ContentCollectionUsersQuery)
    EXEC(@ContentCollectionUsersQuery)


    DECLARE @query NVARCHAR(MAX) = N'
        SELECT 
            lj.Journey_Id AS Content_Collection_Id,
            IIF(ISJSON(lj.Journey_MetaData) = 1 AND JSON_VALUE(lj.Journey_MetaData, ''$.isPublished'') = ''true'', 1, 0) AS Is_Collection_Published,
            ISNULL(m.Module_ID, a.Id) AS Content_Id,
            ISNULL(ma.User_Id, aa.User_Id) AS User_Id,
            ISNULL(ISNULL(ma.Is_Complete, aa.Is_Complete), 0) AS Is_User_Completed,
            ISNULL(ma.Last_Accessed_On, aa.Updated_On) AS Last_Accessed_On,
            (
                CASE 
                    WHEN ISJSON(lj.Journey_MetaData) = 1 AND JSON_VALUE(lj.Journey_MetaData, ''$.isPublished'') = ''true'' AND ISNULL(ma.Published_On,aa.Enrolled_On) IS NOT NULL
                        THEN 
                            CAST(IIF(ISNULL(ma.Published_On, aa.Enrolled_On) > CAST(ISNULL(JSON_VALUE(lj.Journey_MetaData, ''$.publishedOn''), CAST(''1753-1-1'' AS DATETIMEOFFSET)) AS DATETIMEOFFSET), ISNULL(ma.Published_On, aa.Enrolled_On), CAST(ISNULL(JSON_VALUE(lj.Journey_MetaData, ''$.publishedOn''), CAST(''1753-1-1'' AS DATETIMEOFFSET)) AS DATETIMEOFFSET)) AS DATETIME)
                    ELSE NULL
                END
            ) AS Enrolled_On,
            ISNULL(ma.Completed_On, aa.Completed_On) AS Completed_On,
            ISNULL(ma.Completion_Percentage, aa.Percentage_Completion) AS Completion_Percentage,
            jml.Learning_Item_Type AS Learning_Item_Type,
            jml.Mandatory_Item_Id AS Mandatory_Item_Id
        FROM Learner_Journeys AS lj
        '+IIF(@applyContentCollectionIdsFilter = 1, 
            'INNER JOIN OPENJSON('''+@contentCollectionIds+''') AS cci 
                ON cci.[value] = lj.Journey_Id
            ', 
            ''
        )+'
        INNER JOIN Journey_Mandatory_Learning AS jml
            ON lj.Journey_Id = jml.Journey_Id
        LEFT JOIN Modules AS m
            ON jml.Learning_Item_Type = '+ CAST(@JOURNEY_LEARNINGTYPE__MODULE AS NVARCHAR(MAX)) +'
            and m.Module_ID = jml.Learning_Item_Id
        LEFT JOIN Module_Audiences AS ma 
            ON m.Module_ID = ma.Module_id 
            AND (
                (JSON_VALUE(lj.Journey_MetaData, ''$.audienceType'') = '+ CAST(@CONTENT_COLLECTION__AUDIENCE_TYPE__ALL AS NVARCHAR(MAX)) +')
                OR
                (ma.User_Id IS NULL OR EXISTS(SELECT 1 FROM #tblContentCollectionUsers WHERE Content_Collection_Id = lj.Journey_Id AND User_Id = ma.User_Id))
            )
            '+IIF(@applyUserIdsFilter = 1 AND @applyINJoin = 1, 
                '
                    AND ma.User_Id IN (SELECT User_Id FROM #tblFilteredUserIds)
                ',
                ''
            )+'
        LEFT JOIN Artifacts AS a
            ON jml.Learning_Item_Type = '+ CAST(@JOURNEY_LEARNINGTYPE__ARTIFACT AS NVARCHAR(MAX)) +'
            AND '+ CAST(@isArtifactEnabled AS NVARCHAR(MAX)) +' = 1
            and a.Id = jml.Learning_Item_Id
        LEFT JOIN Artifact_Audiences AS aa
            ON a.Artifact_Id = aa.Artifact_Id
            AND (
                (JSON_VALUE(lj.Journey_MetaData, ''$.audienceType'') = '+ CAST(@CONTENT_COLLECTION__AUDIENCE_TYPE__ALL AS NVARCHAR(MAX)) +')
                OR
                (aa.User_Id IS NULL OR EXISTS(SELECT 1 FROM #tblContentCollectionUsers WHERE Content_Collection_Id = lj.Journey_Id AND User_Id = aa.User_Id))
            )
            '+IIF(@applyUserIdsFilter = 1 AND @applyINJoin = 1, 
                '
                    AND aa.User_Id IN (SELECT User_Id FROM #tblFilteredUserIds) 
                ',
                ''
            )+'
        '+IIF(@applyUserIdsFilter = 1 AND @applyINJoin = 0, 
            '
                INNER JOIN #tblFilteredUserIds AS tfui
                    ON tfui.User_Id = ISNULL(ma.User_Id,aa.User_Id) 
            ',
            ''
        )+'
        WHERE lj.Journey_Type = '+ CAST(@JOURNEY_TYPE__CONTENT_COLLECTION AS NVARCHAR(MAX)) +'
    '

    -- PRINT(@query)
    EXEC(@query)
END
GO
---- End of Script 2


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
	@timezoneOffsetInMins INT = NULL ,
	@isReport BIT  = NULL,
	@ignoreFetchCount bit = NULL
AS

BEGIN  
   DROP TABLE IF EXISTS #userPermissions,#tblFilteredBatches,#audienceBatchIds,#moduleBatches,#moduleAudiencesParticipationLogDetail,#classroomModuleUsers  
 

    SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1  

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
    IIF (@endDate IS NOT NULL AND @endDate <> ''  AND @moduleId <> 0, ' batchEndDate <=''' + CAST (CAST(SWITCHOFFSET(@endDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + '''  AND ', '') +   
    IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name = ''' + @sessionName + '''  AND ', '') +
    IIF (@authorNameEncrypted IS NOT NULL AND @authorNameEncrypted <> '', ' bau.[Display_Name] = ''' + @authorNameEncrypted + '''  AND ', ''); 
  END  
  ELSE  
  BEGIN  
  SET @batchFilterQuery =   
    IIF (@batchName IS NOT NULL  AND @batchName <> '', ' batchName LIKE ''%' + @batchName + '%'' AND ', '') +   
    IIF (@userName IS NOT NULL  AND @userName <> '', '((mau.User_Name LIKE ''%' + @userName + '%'' OR mau.First_Name LIKE ''%' + @userName + '%'' OR mau.Last_Name LIKE ''%' + @userName + '%'') OR (bau.User_Name LIKE ''%' + @userName + '%'' OR bau.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'') OR (miu.User_Name LIKE ''%' + @userName + '%'' OR miu.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%''))  AND ', '') +   
    IIF (@email IS NOT NULL  AND @email <> '', ' (mau.Email LIKE ''%' + @email + '%'' OR bau.Email LIKE ''%' + @email + '%'' OR miu.Email LIKE ''%' + @email + '%'')  AND ', '') +   
    IIF (@status IS NOT NULL AND @status <> '', ' batchStatus IN (' + CAST (@status AS NVARCHAR (10)) + ')  AND ', '') +   
    IIF (@startDate IS NOT NULL  AND @startDate <> '' AND @moduleId <> 0, ' batchStartDate >=''' + CAST (CAST(SWITCHOFFSET(@startDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + ''' AND ', '') +   
 
    IIF (@endDate IS NOT NULL AND @endDate <> '' AND @moduleId <> 0, ' batchEndDate <=''' + CAST (CAST(SWITCHOFFSET(@endDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + '''  AND ', '') +   
    IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name LIKE ''%' + @sessionName + '%''  AND ', '') +   
    IIF (@authorName IS NOT NULL AND @authorName <> '', 'bau.User_Name LIKE ''%'+ @authorName +'%'' OR bau.First_Name LIKE ''%' + @authorName + '%'' OR bau.Last_Name LIKE ''%' + @authorName + '%'' OR bau.[Display_Name] LIKE ''%' + @authorName + '%''  AND ', '');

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
    WHERE  [module].Module_Id = @moduleId 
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
		WHERE  Module_ID = @moduleId
  
		UNION ALL  
  
		SELECT Instructor_User_Id,Batch_Id from Module_Batch_Instructors WHERE Module_Id = @moduleId 
  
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
    WHERE  Module_Id = @moduleId   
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
  
  
  
    DECLARE @Query AS NVARCHAR (MAX) = NULL;  
    SET @Query = 'INSERT INTO #tblFilteredBatches  
    SELECT distinct mb.* from #moduleBatches mb  
 INNER JOIN Users bau On bau.User_Id =  mb.batchAuthorId  
 ' + ISNULL(@requiredJoinsQuery, '') + ' ' + ISNULL(@batchFilterQuery, '') + '
 '+IIF(@ignoreFetchCount IS NOT NULL AND @ignoreFetchCount = 1 ,'','
		 ORDER BY ' + @orderBy + ' ' + @orderByType + '  
		 OFFSET ' + CAST (@offset AS NVARCHAR (100)) + ' ROWS FETCH NEXT ' + CAST (@limit AS NVARCHAR (100)) + ' ROWS ONLY
');  
   
  EXECUTE (@Query);  
  

  IF(@isReport IS NOT NULL AND @isReport = 1)
  BEGIN
	 SELECT batchId FROM  #tblFilteredBatches ;
	 RETURN;
  END

    SELECT COUNT([batch].batchId)  
    FROM   #moduleBatches AS [batch]  ;
 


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
 

	 SELECT  Batch_id AS batchId,COUNT(Module_SessionRecord_Id) as sessionCount FROM   Batch_Sessions  
           INNER JOIN  
           #tblFilteredBatches AS mb  
           ON mb.moduleId = Module_Id AND mb.batchId = Batch_id  
		GROUP BY Batch_id;  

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
   SELECT participantMode, batchId 
   FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta  
           INNER JOIN  
           #tblFilteredBatches AS moduleBatch  
           ON audMeta.batchId = moduleBatch.batchId  
WHERE  module_audiences.Module_ID = @moduleId  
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
    WHERE  ma.Module_ID = @moduleId 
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
    WHERE   invite.Module_ID = @moduleId;  
  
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
 WHERE  MBI.Module_ID = @moduleId;  
  
 SELECT FA.Attachment_Context_Id AS attachmentContextId,  
 FA.Attachment_Context_Type AS attachmentContextType,  
 FA.Attachment_Id AS attachmentId,  
 FA.Orginal_File_Url AS fileUrl  
 from File_Attachments FA  
 INNER JOIN #tblFilteredBatches ON FA.Attachment_Context_Id = #tblFilteredBatches.batchId  
 AND FA.Attachment_Context_Type = 7 -- Batch attachment  
  
END
GO
---- End of Script 3


CREATE   OR ALTER   PROCEDURE [GetInviteTabInfoForExport]          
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
    @timezoneOffsetInMins INT = NULL ,      
    @ignoreFetchCount BIT  = null      
         
 --SET @moduleId = 7122      
 --SET @limit = 20      
 --SET @fetchFutureBatches = 0      
 --SET @offset = 0      
 --SET @orderByType = 'desc'      
 --SET @timezoneOffsetInMins = 330      
 --SET @ignoreFetchCount = 0     
 --SET @email = 'test'    
 --SET @searchText = 'Nomination Batch'      
    
 AS    
 BEGIN      
      
DECLARE @isReport BIT = 1      
      
DROP TABLE IF EXISTS #tblBatchIds      
CREATE TABLE #tblBatchIds ( batchId INT);      
      
  INSERT INTO #tblBatchIds      
  EXEC GetBatchListWithCounts        
  @moduleId,@userId,@skillMasterUserContextsId,@deliverClassroomModulesSkillLevelPermission,@addClassroomModulesSkillLevelPermission,      
  @viewClassroomModulesSkillLevelPermission,@addClassroomBatchesSkillLevelPermission,@searchText,@offset,@fetchFutureBatches,@limit,       
  @orderBy,@orderByType,@batchesToExclude,@batchName,@userName,@email,@authorName,@userNameEncrypted,@emailEncrypted,@authorNameEncrypted,       
  @status,@startDate,@endDate,@sessionName,@timezoneOffsetInMins,@isReport,@ignoreFetchCount      
      
 --Declaring variables      
 DECLARE @noAction int = 0,@niminated INT = 1,@declined INT = 2,@confirmed INT = 1, @waiting INT = 2 ;      
      
 -- Drop the temp tables      
 DROP TABLE IF EXISTS #RawParticipationLogDetail;      
 DROP TABLE IF EXISTS #NominatedUserDetails;      
 DROP TABLE IF EXISTS #ModuleAudiencesParticipationLogDetail;      
      
 CREATE TABLE #RawParticipationLogDetail (      
  ModuleId INT,      
  batchId INT,      
  User_Id INT,      
  participantMode INT      
 );      
      
 INSERT INTO #RawParticipationLogDetail (ModuleId, batchId, User_Id, participantMode)      
 SELECT      
  ma.Module_ID AS ModuleId,      
  audMeta.batchId,      
  User_Id,      
  participantMode      
 FROM Module_Audiences ma      
  CROSS APPLY      
   (      
    SELECT      
     JSON_VALUE(Audience_Metadata, '$.participantMode') AS participantMode,      
     JSON_VALUE(Audience_Metadata, '$.batchId') AS batchId      
    UNION      
    SELECT      
     participantMode,      
     batchId      
    FROM OPENJSON(Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')      
   ) AS audMeta      
  JOIN #tblBatchIds on #tblBatchIds.batchId = audMeta.batchId    
  JOIN Module_Batches mb ON mb.Module_Id = ma.Module_ID AND mb.Batch_Id = #tblBatchIds.batchId      
  AND ISJSON(Audience_Metadata) = 1 AND CAST(JSON_VALUE(mb.Batch_MetaData, '$.isNominationBatch') AS BIT) = 0;      
      
 CREATE TABLE #NominatedUserDetails (      
  moduleId INT,      
  batchId INT,      
  noActionUsers INT,      
  nominatedUsers INT,      
  declinedUsers INT      
 );      
      
 INSERT INTO #NominatedUserDetails (moduleId, batchId, noActionUsers, nominatedUsers, declinedUsers)      
 SELECT      
  mn.Module_Id AS moduleId,      
  mn.Batch_Id AS batchId,      
  SUM(CASE WHEN mn.User_Status = @noAction AND rpd.participantMode IS NULL THEN 1 ELSE 0 END) AS noActionUsers,      
  SUM(CASE WHEN mn.User_Status = @niminated THEN 1 ELSE 0 END) AS nominatedUsers,      
  SUM(CASE WHEN mn.User_Status = @declined THEN 1 ELSE 0 END) AS declinedUsers      
 FROM Module_Nomination_Invitees mn      
 JOIN  #tblBatchIds on #tblBatchIds.batchId = mn.Batch_Id    
 LEFT JOIN #RawParticipationLogDetail rpd ON rpd.batchId = mn.Batch_Id AND rpd.User_Id = mn.User_Id      
 GROUP BY mn.Module_Id, mn.Batch_Id;      
      
 CREATE TABLE #ModuleAudiencesParticipationLogDetail (      
  ModuleId INT,      
  batchId INT,      
  confirmedUsers INT,      
  waitListUsers INT      
 );      
      
 INSERT INTO #ModuleAudiencesParticipationLogDetail (ModuleId, batchId, confirmedUsers, waitListUsers)      
 SELECT      
  rpd.ModuleId,      
  rpd.batchId,      
  SUM(CASE WHEN rpd.participantMode = @confirmed THEN 1 ELSE 0 END) AS confirmedUsers,      
  SUM(CASE WHEN rpd.participantMode = @waiting THEN 1 ELSE 0 END) AS waitListUsers      
 FROM #RawParticipationLogDetail rpd      
 GROUP BY rpd.ModuleId, rpd.batchId;      
      
      
DECLARE @query nvarchar(max) =       
  'SELECT       
  mb.Batch_Name AS [BatchName],      
  CASE mb.Batch_Status      
   WHEN 1 THEN ''Draft''      
   WHEN 2 THEN ''Published''      
   WHEN 3 THEN ''Attendance Marked''      
  END AS [Status],      
  ISNULL(CAST(FORMAT(SWITCHOFFSET(mb.Batch_Start_Date,'+CAST(@timezoneOffsetInMins AS nvarchar(Max))+'), ''dd/MM/yyyy h:mm tt'') AS nvarchar(1000)),''NA'') AS [StartDate],      
  ISNULL(CAST(FORMAT(SWITCHOFFSET(mb.Batch_End_Date,'+CAST(@timezoneOffsetInMins AS nvarchar(Max))+'), ''dd/MM/yyyy h:mm tt'') AS nvarchar(1000)),''NA'') AS [EndDate],      
  JSON_VALUE(mb.Batch_MetaData, ''$.venue'') AS [Venue],      
  CASE       
   WHEN CAST(JSON_VALUE(mb.Batch_MetaData, ''$.isNominationBatch'') AS BIT) = 1      
    THEN nud.nominatedUsers       
   ELSE mapd.confirmedUsers       
  END AS [Confirmed],       
  CASE       
   WHEN CAST(JSON_VALUE(mb.Batch_MetaData, ''$.isNominationBatch'') AS BIT) = 1      
    THEN 0      
   ELSE mapd.waitListUsers      
  END AS [Waitlisted],      
  nud.noActionUsers AS [Notresponded],      
  nud.declinedUsers AS [Declined],      
  bs.Session_Name AS [SessionName],      
  CAST(FORMAT(SWITCHOFFSET(bs.Session_Start_Date,'+CAST(@timezoneOffsetInMins AS nvarchar(Max))+'), ''dd/MM/yyyy h:mm tt'') AS nvarchar(1000)) AS [SessionStartDate],      
  CAST(FORMAT(SWITCHOFFSET(bs.Session_End_Date,'+CAST(@timezoneOffsetInMins AS nvarchar(Max))+'), ''dd/MM/yyyy h:mm tt'') AS nvarchar(1000)) AS [SessionEndDate],      
  JSON_VALUE(bs.Session_metadata, ''$.additionalNote'') AS [AdditionalNote],      
  CAST(JSON_VALUE(mb.Batch_MetaData, ''$.isNominationBatch'') AS BIT) as [NominationAvailable],      
  U.Display_Name as [BatchAuthor]      
      
 FROM Module_Batches mb       
 JOIN #tblBatchIds ON #tblBatchIds.batchId = mb.Batch_Id     
 JOIN Users U on U.User_Id = mb.Created_By      
 LEFT JOIN #NominatedUserDetails nud ON nud.moduleId = mb.Module_Id AND nud.batchId = mb.Batch_Id      
 LEFT JOIN #ModuleAudiencesParticipationLogDetail mapd ON mapd.batchId = mb.Batch_Id AND mapd.ModuleId = mb.Module_Id      
 LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id AND bs.Module_Id = mb.Module_Id      
 ORDER BY '+IIF(@orderBy IS NULL,'mb.Batch_Id',@orderBy)+' '+IIF(@orderByType IS NULL,'desc',@orderByType)+';      
 '      
      
 EXEC(@query)      
       
END 

GO
---- End of Script 4


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentAnalytics]
	@assignmentIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@adminUserId INT,
	@offSet INT = 0,
	@rowCount INT = 100,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@viewType INT = 10,
	@isReport BIT = 0,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@searchText NVARCHAR(150) = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null
AS
BEGIN

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

CREATE TABLE #tblActivityIds
(
  Activity_ID INT
);

INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@assignmentIds,',');

	DECLARE @Query AS NVARCHAR(MAX);

	CREATE TABLE #tblGradings
	(
	  assignmentId INT,
	  totalGrading decimal(18,2)
	);

	DECLARE @moduleId INT 
	SET @moduleId = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = (Select top 1 Activity_ID from #tblActivityIds));

	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)
	IF (ISNULL(@columnEncrytpionEnabled, 0) = 1)
	BEGIN
		INSERT INTO #tblFilteredUserIds
		EXEC FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,null
	END
	ELSE
	BEGIN		
		insert into #tblFilteredUserIds
		EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,null,null,@searchText,null,null,null
	END
	CREATE TABLE #tblUserIds ( UserId INT, DisplayName NVARCHAR(MAX), UpdatedOn Datetime )
	
	Declare @paginatedQuery nvarchar(max)
	Set @paginatedQuery = '	INSERT INTO #tblUserIds  
							SELECT DISTINCT Module_Audiences.User_Id,' + IIF ('true' = @ColumnEncrytpionEnabled, 'null', ' U.Display_Name') + ',U.Updated_On
							FROM Module_Audiences 
							INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Module_Audiences.User_Id
							Inner Join Users U on Module_Audiences.User_Id= U.User_Id
							WHERE Module_ID = ' + cast(@moduleId as nvarchar(20)) +'
							'+case when @isPaginated = 1
							then
							+' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' U.Updated_On',' U.Display_Name') 
							+' OFFSET '+cast(@offSet as nvarchar(20))+' ROWS 
							FETCH NEXT '+cast(@rowCount as nvarchar(20))+' ROWS ONLY
							'
							else ' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' U.Updated_On',' U.Display_Name') end
							+
							'
	'
	EXEC(@paginatedQuery)

	DECLARE @ColumnName AS NVARCHAR(MAX)
	DECLARE @TableColumns AS NVARCHAR(MAX)


	SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
			+ QUOTENAME(Field_Name)
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


	SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
			+ columnName
	FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

	CREATE TABLE #tblUserDetails
	(
	User_Id INT,
	User_Status INT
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
	User_Status,
	Organisation_Meta_Data_Definitions.Field_Name as fieldName,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	from Users
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
	left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	) as sourcetable
	PIVOT 
	(
	MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable
	'
	EXEC(@Query)


INSERT INTO #tblGradings
		select Assignment_Id,SUM(cast(ROUND(maxPoint,2) as decimal(18,2))) from Assignments 
		JOIN #tblActivityIds on Assignment_Id = #tblActivityIds.Activity_ID	
		CROSS APPLY
		OPENJSON(Grading_Settings,'$.grades')
		WITH
		(
			maxPoint VARCHAR(10) '$.maxPoint'
		)
		where 
		Grading_Settings is not null and
		Grading_Settings <> '' and
		ISJSON(Grading_Settings) > 0 and
		ISNULL(maxPoint,'') <> '' 
		group by Assignment_Id


	CREATE TABLE #tblAssignmentUserScores
	(
		User_Id int,
		Assignment_Id INT,
		Total_Score decimal(18,2),
		User_Score decimal(18,2),
		Participant_Status int
	)

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	User_Id as User_Id,
	Assignment_Scores_View.Activity_Id as Assignment_Id,
	(select top 1 totalGrading from #tblGradings where assignmentId = Assignment_Scores_View.Activity_Id) as Total_Score,
	Avg_Score as User_Score,
	CASE WHEN Avg_Score IS NOT NULL THEN 4 ELSE Participant_Status END as Participant_Status
	from Assignment_Scores_View 
	JOIN #tblActivityIds on Assignment_Scores_View.Activity_Id = #tblActivityIds.Activity_ID

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	UserId as User_Id,
	Assignment_Id,
	(select top 1 totalGrading from #tblGradings Where assignmentId = Assignment_Id) as Total_Score,
	NULL as User_Score,
	0 as Participant_Status
	FROM #tblUserIds 
	left join #tblAssignmentUserScores ON #tblUserIds.UserId = #tblAssignmentUserScores.User_Id
	WHERE #tblAssignmentUserScores.User_Id IS NULL

	DECLARE @filterQuery NVARCHAR(MAX) 
	SET @filterQuery = '';
	IF @viewType = 10
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores)
	End
	ELSE 
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores where Participant_Status =  @viewType)
		SET @filterQuery = ' where Participant_Status = '+cast(@viewType as varchar(10))+' '
	END

	DECLARE @aliasForUserFullName NVARCHAR(100) 
	SET @aliasForUserFullName = case when @isReport = 1 then '[User Name]' else '[User Full Name]' end
	DECLARE @aliasForUserName NVARCHAR(100) 
	SET @aliasForUserName = case when @isReport = 1 then '[User Id]' else '[User Name]' end

	--Mark Score as NULL if not completed--
	DECLARE @activityId int = (select top 1 Activity_ID from #tblActivityIds)
	DECLARE @json NvarChar(MAX) = (select Activity_Meta_Information from Activities where Activity_ID=@activityId)
	Declare @minEvaluators int = (select minEvaluatorCount
	from openjson(@json)
	with (minEvaluatorCount int))
	print (@minEvaluators)
	DECLARE @passPercentage int = (select passPercentage
	from openjson(@json)
	with (passPercentage int)) 
	Declare @isPassNeeded bit = (select isPassNeeded
	from openjson(@json)
	with (isPassNeeded bit))
	print (@isPassNeeded)
	if (@isPassNeeded=1)
	begin
		--drop table #gradedByEvaluators
		create table #gradedByEvaluators (User_Id int, Graded_By_Evaluators_Count int)
		--drop table #evaluatorMapping
		create table #evaluatorMapping (User_Id int, jsonValue nvarchar(max))
		insert into #evaluatorMapping select u.UserId, User_Response_MetaData from Question_User_Responses q
		join #tblUserIds u on q.User_Id=u.UserId
		where Question_Id = (select top 1 Question_Id from Question_Collection where Question_Context_Id=@ActivityId)
	
		insert into #gradedByEvaluators 
		select user_id, 0 from #evaluatorMapping where jsonValue=''

		delete from #evaluatorMapping
		where jsonValue=''

		insert into #gradedByEvaluators
		SELECT e.User_Id, 
		count(additionalEvaluations.gradedByUserId)
		FROM #tblUserIds u
		join #evaluatorMapping e on u.UserId=e.User_Id
		OUTER APPLY OPENJSON (jsonValue, N'$.additionalEvaluations')
		  WITH (
			gradedByUserId int)
			  AS additionalEvaluations		
		group by e.User_Id
		
		update #gradedByEvaluators
		set Graded_By_Evaluators_Count = Graded_By_Evaluators_Count+(select count(gradedByUserId) from openjson(jsonValue)
		with (gradedByUserId varchar(20) '$.gradedByUserId')) from #evaluatorMapping e join #tblUserIds u on e.User_Id=u.UserId
		where #gradedByEvaluators.User_id=e.User_Id

		update #tblAssignmentUserScores
		set User_Score = null where User_Id in 
		(Select User_Id from #gradedByEvaluators where Graded_By_Evaluators_Count < @minEvaluators)
	end

	SET @Query = 
	N'	
	select 
	participantUserDetails.Display_Name as '+@aliasForUserFullName+',
	participantUserDetails.User_Name as '+@aliasForUserName+',
	'+case when @isReport = 0
	then
	'participantUser.User_Id,'
	else  '' end +'
	participantUserDetails.Email as [User Email],
	Total_Score as [Total Score],
	case when Participant_Status = 3 then null else User_Score end as [User Score],
	case when User_Score is not null then cast((User_Score/Total_Score*100) as decimal(18,2)) else null end as [Score Percentage],
	'+case when @passPercentage > 0
	then+
		'case when User_Score is not null then 
		case when cast((User_Score/Total_Score*100) as int)>='+CAST(@passPercentage AS varchar)+' then ''PASS''
		else ''FAIL'' end
		else null end'
	else  +
		' case when User_Score is not null then
		''PASS''
		else null end' end +' as [Result],'+
	' case when User_Score is not null then (select count(Attempt_Number)+1 from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id)
	else null end
	as [AttemptCount],
	case when Participant_Status = 0 then
	''Not Started''
	when Participant_Status = 1 then
	''In Progress''
	when Participant_Status IN(2,3) then
	''Submitted and Not Graded''
	when Participant_Status = 4 then
	''Submitted and Graded'' else
		null
	end as [Participant Status],
	Module_Audiences.Published_On as [Enrolled On],
	case when Participant_Status != 0 then
	(
		SELECT MIN(Start_Time) from Learner_Activity_Analytics where Activity_Id IN ('+ @assignmentIds +') and USER_ID = #tblAssignmentUserScores.User_Id
	)else
		null
	end as [Started On],
	(select count(Attempt_Number) from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id) as [ReattemptCount],
	Learner_Activity_Completion.Completed_On as [Completed On],
	'+ @ColumnName + '
	from #tblAssignmentUserScores 
	LEFT JOIN Module_Audiences on #tblAssignmentUserScores.User_Id = Module_Audiences.User_Id and Module_Audiences.Module_ID = '+ (cast( @moduleId as varchar(10))) +'
	LEFT JOIN Learner_Activity_Completion on #tblAssignmentUserScores.User_Id = Learner_Activity_Completion.User_Id and Learner_Activity_Completion.Activity_Id IN ('+ @assignmentIds +')
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = #tblAssignmentUserScores.User_Id
	INNER JOIN Users as participantUserDetails on participantUserDetails.User_Id = participantUser.User_Id 
	'+@filterQuery + 
	''

	EXEC(@Query)

END


GO
---- End of Script 5


/****** Object:  StoredProcedure [dbo].[GetUserDetails]    Script Date: 22-08-2022 5.37.54 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT,
	@fetchAllowedViews BIT = 0,
	@userStatus NVARCHAR(max) = '[1,2,3,4]',
	@includeDeletedUser BIT = 0,
	@includeManagerDetail BIT = 1,
	@includeDates BIT = 1,
	@includePreferredLanguage BIT = 1,
	@timezoneOffsetInMins INT = 0,
	@includeUserId BIT = 0,
	@includeUserProfilePic BIT = 0
AS
BEGIN

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

--DROP TABLE IF EXISTS #tblUserContext
--DROP TABLE IF EXISTS #tblDeletedUserContext
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblUserStatusLog
--DROP TABLE IF EXISTS #tblUserManagerSummary
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblUserManagers
--DROP TABLE IF EXISTS #tblUserSessions

CREATE TABLE #tblUserContext
(
User_Id INT,
User_Context_Names NVARCHAR(200)
)

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

CREATE TABLE #tblUserStatusLog
(
User_Id INT,
Deactivation_on DATETIME
)

CREATE TABLE #tblUserManagerSummary
(
User_Id INT
)

CREATE TABLE #tblUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblUserIds ON #tblUserIds (User_Id);

CREATE TABLE #tblUserManagers
(
User_Id INT,
Manager_Id INT,
Manager_Type_Id INT,
Updated_On DateTime
)

CREATE TABLE #tblUserSessions
(
User_Id INT,
Login_Time NVARCHAR(50)
)
    DECLARE @UdfHeaderColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerHeaderColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerHeaderColumnUserName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerColumnUserName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerTableColumns AS NVARCHAR (MAX) = NULL;
    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    DECLARE @DeletedUsersQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @includeDeactivatedOn AS BIT = NULL;
    DECLARE @capturePreferredLanguage AS NVARCHAR (10) = NULL;
    DECLARE @columnEncryptionEnabled AS BIT = NULL;
    SET @columnEncryptionEnabled = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
IF @fetchAllowedViews = 1
BEGIN
	SET @Query = N'
	insert into #tblUserContext
	select	
	Users.User_Id,
	STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
	from OPENJSON(User_Contexts,''$'') 
	inner join UserContext_View on value = User_Context_Id
	FOR XML PATH('''')), 1, 1, '''')
	FROM Users
	where ISJSON(User_Contexts) = 1 '
	 + IIF(@userIds is not null,' and User_Id in (' + @userIds + ')','')

	EXEC(@Query)	
END


IF @includeDeletedUser = 1
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id FROM Users_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserManagers
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id 
	UNION
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions_DELETED 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'

	EXEC(@Query)
END
ELSE
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'
	

	EXEC(@Query)
END
    SET @capturePreferredLanguage = (SELECT JSON_VALUE(Setting_Value, '$.clientDefaults.capturePreferredLanguage')
                                     FROM   Application_settings
                                     WHERE  Setting_Id = 42);
    SELECT @UdfHeaderColumnName = ISNULL(@UdfHeaderColumnName + ',', '') + udfHeaderColumnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS udfHeaderColumnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    IF (@includeManagerDetail = 1)
        BEGIN
            SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerSummary.[' + Manager_Type_Name + ' User_Id]) as [' + Manager_Type_Name + ' (Manager Type)]' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerSummary.[' + Manager_Type_Name + ' User_Id]) as [' + Manager_Type_Name + ' User Id (Manager Type)]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerColumnName = ISNULL(@ManagerColumnName + ', ', '') + QUOTENAME(Manager_Type_Name)
            FROM   (SELECT DISTINCT Manager_Type_Name AS Manager_Type_Name,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerColumnUserName = ISNULL(@ManagerColumnUserName + ', ', '') + QUOTENAME(Manager_Type_Name)
            FROM   (SELECT DISTINCT CONCAT(Manager_Type_Name, ' ', 'User Id') AS Manager_Type_Name,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnUserIds;
            SELECT @ManagerTableColumns = ISNULL(@ManagerTableColumns + ', ', '') + columnName
            FROM   (SELECT DISTINCT QUOTENAME(Manager_Type_Name + ' User_Id') + ' VARCHAR(1000)' AS columnName,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnNames;
            SET @Query = 'ALTER TABLE #tblUserManagerSummary ADD ' + @ManagerTableColumns;
            EXECUTE (@Query);
            SET @Query = N'
		insert into #tblUserManagerSummary
		Select p1.User_Id, ' + @ManagerColumnName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 User_Id from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblUserIds
			inner join Users on #tblUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		';
EXEC(@Query)

IF @includeDeletedUser = 1
BEGIN
	SET @Query =
		N'
			insert into #tblUserManagerSummary
			Select p1.User_Id, ' + @ManagerColumnName + ' from
			(select * from
			(
				select 
				Users_Deleted.User_Id,
				Manager_Type_Name as Manager_Type_Name,		
				(
					select top 1 User_Id from Users
					where User_Id = #tblUserManagers.Manager_Id
				) as Manager_Name
				from #tblUserIds
				inner join Users_Deleted on #tblUserIds.User_Id = Users_Deleted.User_Id 
				left join #tblUserManagers on Users_Deleted.User_Id = #tblUserManagers.User_Id
				left join Manager_Type_Definitions on #tblUserManagers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
			) as PivotTable) as p1
			';
                    EXECUTE (@Query);
                END
        END
    DECLARE @allowedUserIdsForAdminAccessCount AS INT = NULL;
    SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id)
                                              FROM   GetAllowedUserIdsForAdminAccess(@adminUserId));
    IF @allowedUserIdsForAdminAccessCount > 0
        BEGIN
            INSERT INTO #tblAllowedUserIds
            SELECT User_Id
            FROM   GetAllowedUserIdsForAdminAccess(@adminUserId);
            IF NOT EXISTS (SELECT User_Id
                           FROM   #tblAllowedUserIds
                           WHERE  User_Id = @adminUserId)
                BEGIN
                    INSERT  INTO #tblAllowedUserIds (User_Id)
                    VALUES                         (@adminUserId);
                END
        END
    IF EXISTS (SELECT value
               FROM   OPENJSON (@userStatus)
               WHERE  value IN (2, 3))
        BEGIN
            SET @Query = N'
	insert into #tblUserStatusLog 
	select User_Id,max(Changed_On) from users_status_log 
	where New_User_Status in (2,3) 
	' + IIF (@userIds IS NOT NULL, ' and User_Id in (' + @userIds + ')', '') + '
	group by User_Id
	';
            EXECUTE (@Query);
            SET @includeDeactivatedOn = 1;
        END
    IF @includeDeletedUser = 1
        BEGIN
            SET @includeDeactivatedOn = 1;
            CREATE TABLE #tblDeletedUserContext (
                User_Id            INT           ,
                User_Context_Names NVARCHAR (200)
            );
            IF @fetchAllowedViews = 1
                BEGIN
                    SET @DeletedUsersQuery = N'
			insert into #tblDeletedUserContext
			select	
			Users_Deleted.User_Id,
			STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
			from OPENJSON(User_Contexts,''$'') 
			inner join UserContext_View on value = User_Context_Id
			FOR XML PATH('''')), 1, 1, '''')
			FROM Users_Deleted
			where ISJSON(User_Contexts) = 1 ' + IIF (@userIds IS NOT NULL, ' and User_Id in (' + @userIds + ')', '');
                    EXECUTE (@DeletedUsersQuery);
                END
            SET @DeletedUsersQuery = N'
	select 
    '+ IIF(@includeUserId = 1, 'Users_Deleted.User_Id as [Id],', '') +'
	'+ IIF(@includeUserProfilePic = 1, 'Users_Deleted.Profile_Pic as [profilePic],', '') +'
	Display_Name as [User Name],
	First_Name as [First Name],
	Last_Name as [Last Name],
	Users_Deleted.User_Name as [User Id],
	Email as [User Email],
	Mobile_Number as [Mobile Number],
	''Deleted'' as Status,
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Created On],
	CAST(SWITCHOFFSET(Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Modified Date],
	CAST(SWITCHOFFSET(Login_Time,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Login Date],', '') + '
	' + IIF (@capturePreferredLanguage = 'true'
                                                                                                                                                                                                                                                                                                                                                                                       AND @includePreferredLanguage = 1, 'case when User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],', '') + '
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Deleted On / Deactivated on],', '') + '
	' + IIF (@fetchAllowedViews = 1, 'User_Context_Names as [Allowed Views],', '') + '
	' + IIF (@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName + ',', '') + '
	' + IIF (@ManagerHeaderColumnUserName <> '', @ManagerHeaderColumnUserName + ',', '') + '
	' + @UdfHeaderColumnName + '
	from Users_Deleted
	' + IIF (@fetchAllowedViews = 1, 'inner join #tblDeletedUserContext on Users_Deleted.User_Id = #tblDeletedUserContext.User_Id', '') + '
	' + IIF (@includeManagerDetail = 1, ' left join #tblUserManagerSummary on Users_Deleted.User_Id = #tblUserManagerSummary.User_Id ', '') + 'left join UDF_Summary on Users_Deleted.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users_Deleted.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users_Deleted.User_Preferred_language = Constants_Language.Disprz_Language_code
	where Users_Deleted.User_Id in (' + ISNULL(@userIds, 'Users_Deleted.User_Id') + ') and 
	(
		' + CAST (@allowedUserIdsForAdminAccessCount AS VARCHAR (20)) + ' = 0
		OR
		Users_Deleted.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) ';
        END
    IF @userStatus IS NOT NULL
        BEGIN
            SET @Query = N'
	select
	'+ IIF(@includeUserId = 1, 'Users.User_Id as [Id],', '') +'
	'+ IIF(@includeUserProfilePic = 1, 'Users.Profile_Pic as [profilePic],', '') +'
	Users.Display_Name as [User Name],
	Users.First_Name as [First Name],
	Users.Last_Name as [Last Name],
	Users.User_Name as [User Id],
	Users.Email as [User Email],
	Users.Mobile_Number as [Mobile Number],
	case when Users.User_Status = 1 then ''Active'' when Users.User_Status = 2 then ''Inactive'' when Users.User_Status = 3 then ''Locked'' when Users.User_Status = 4 then ''Guest'' else ''Active'' end as Status,
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Users.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Created On],
	CAST(SWITCHOFFSET(Users.Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Modified Date],
	CAST(SWITCHOFFSET(Login_Time,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Login Date],', '') + '
	' + IIF (@capturePreferredLanguage = 'true'
			AND @includePreferredLanguage = 1, 'case when Users.User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],', '') + '
	' + IIF (@includeDeactivatedOn = 1
            AND @includeDates = 1, 'case when Users.User_Status = 1 OR Users.User_Status = 4 then null when Users.User_Status = 2 OR Users.User_Status = 3 then Isnull(CAST(SWITCHOFFSET(Deactivation_on,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME), CAST(SWITCHOFFSET(Users.Updated_on,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)) else null end as [Deleted On / Deactivated on],', '') + '
	' + IIF (@fetchAllowedViews = 1, 'User_Context_Names as [Allowed Views],', '') + '
	' + IIF (@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName + ',', '') + '
	' + IIF (@ManagerHeaderColumnUserName <> '', @ManagerHeaderColumnUserName + ',', '') + '
	' + @UdfHeaderColumnName + '
	from Users
	' + IIF (@fetchAllowedViews = 1, 'inner join #tblUserContext on Users.User_Id = #tblUserContext.User_Id', '') + '
	left join #tblUserManagerSummary on Users.User_Id = #tblUserManagerSummary.User_Id
	left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users.User_Preferred_language = Constants_Language.Disprz_Language_code
	left join #tblUserStatusLog on  Users.User_Id = #tblUserStatusLog.User_Id
	where Users.User_Id in (' + ISNULL(@userIds,'Users.User_Id') + ') and
	(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Users.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) AND Users.User_Status in ( select value from openjson(''' + @userStatus + '''))
	' + IIF (@includeDeletedUser = 1, 'union ' + @DeletedUsersQuery + '', '') + '
	order by ' + IIF (@columnEncryptionEnabled = 1, 'CAST(SWITCHOFFSET(Users.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)', 'Users.Display_Name ');
            EXECUTE (@Query);
        END
    ELSE
        BEGIN
            IF @includeDeletedUser = 1
                BEGIN
                    SET @DeletedUsersQuery = @DeletedUsersQuery + ' order by ' + IIF (@columnEncryptionEnabled = 1, 'CAST(SWITCHOFFSET(Users_DELETED.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)', 'Users_Deleted.Display_Name ');
		    EXEC(@DeletedUsersQuery)
                END
        END
END

GO
---- End of Script 6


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
            OR
            (U.User_Name IS NOT NULL AND U.User_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
			OR
			(U.Display_Name IS NOT NULL AND U.Display_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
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
            OR
            (U.User_Name IS NOT NULL AND U.User_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
			OR
			(U.Display_Name IS NOT NULL AND U.Display_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
        )',''
    )+
    'ORDER BY ' + IIF (@columnEncrytpionEnabled = 1, ' u.Updated_On', ISNULL(@orderBy,' u.Display_Name')) +'
    '+ ISNULL(@orderByType, 'ASC')+'
    OFFSET '+CAST(@offset as NVARCHAR(10))+' ROWS FETCH NEXT '+CAST(@limit as NVARCHAR(10))+' ROWS ONLY'    

	EXEC(@teamDetailsQuery)
	
END
GO
---- End of Script 7


CREATE OR ALTER PROCEDURE GetBatchSessionAttendance
	@userId INT,
	@offset INT, 
	@limit INT, 
	@status NVARCHAR(10), 
	@startDate DATETIME, 
	@endDate DATETIME, 
	@timezoneOffsetInMins INT = 330,
	@fetchOnlyMSD BIT = 0
AS
BEGIN
DECLARE @MS_TEAMS_D INT =  50004 
DROP TABLE IF EXISTS #totalModuleBatches, #filterBatches

SELECT [batch].[Batch_Id] AS batchId,  
           [batch].[Batch_Name] AS batchName,  
           [batch].[Batch_Start_Date] AS batchStartDate,  
           [batch].[Batch_End_Date] AS batchEndDate,  
           [batch].[Batch_MetaData] AS batchMetaData,  
           [batch].[Batch_Status] AS batchStatus,  
           [batch].[Created_By] AS batchAuthorId,  
           [batch].[Module_Id] AS moduleId,
		   [batch].[Created_By] AS createdBy
    INTO   #totalModuleBatches  
    FROM   Module_Batches AS [batch]  
    WHERE  ([batch].Created_By = @userId   
		   OR EXISTS (SELECT Instructor_User_Id  
                                 FROM   Module_Batch_Instructors AS [moduleBatchInstructor]  
                                 WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id  
                                        AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id  
                                        AND [moduleBatchInstructor].Instructor_User_Id = @userId)
			)

			AND  Batch_Status = @status  AND  CAST(SWITCHOFFSET(Batch_Start_Date,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
			AND  CAST(SWITCHOFFSET(Batch_End_Date,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
			AND CAST(JSON_VALUE(Batch_MetaData,'$.isNominationBatch') as BIT) = 0 
 
 CREATE TABLE #filterBatches
  (
	  batchName nvarchar(max), 
	  sessionName nvarchar(max), 
	  startDate DateTime, 
	  endDate DateTime, 
	  batchId int,
	  SessionId INT,
	  moduleName nvarchar(max), 
	  moduleId Int, 
	  skillId int, 
	  skillName nvarchar(max), 
	  programId int, 
	  programName nvarchar(max), 
	  isSession bit,
	  isAlreadySync bit,
	  isVirtualSession Bit,
	  isMSTeamsD bit,
	  isMSDSyncAvailable BIT
  )

-------Insertion for Batch Session without MS-Teams(D)-------------------
IF(@fetchOnlyMSD = 0)
BEGIN
	INSERT INTO #filterBatches
		SELECT 
		#totalModuleBatches.batchName,
		BS.Session_Name,
		 CASE 
			WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_Start_Date
			ELSE #totalModuleBatches.batchStartDate 
		 END,
		  CASE 
			WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_End_Date
			ELSE #totalModuleBatches.batchEndDate 
		 END,
		 #totalModuleBatches.batchId,
		 BS.Module_SessionRecord_Id,
		 M.Module_Name,
		 M.Module_ID,
		 S.Skill_ID,
		 S.Skill_Name,
		 P.Program_Id,
		 P.Program_Name,
		 CASE 
			WHEN BS.Module_SessionRecord_Id is not null THEN 1
			ELSE 0
		 END,
		 CASE 
			WHEN JSON_VALUE(Mapping_Meta_Data,'$.meetingEndTime') IS NULL THEN 0
			ELSE 1
		 END,
		 CASE 
			WHEN LSEM.Entity_Id is not null THEN 1
			ELSE 0
		 END,
		 0,
		 0
		FROM #totalModuleBatches
		JOIN Modules M on M.Module_ID = #totalModuleBatches.moduleId
		JOIN Skills S on S.Skill_ID = M.Skill_ID  
		JOIN Programs P on P.Program_Id = S.Program_Id
		LEFT JOIN Batch_Sessions BS on #totalModuleBatches.batchId = BS.Batch_id
		LEFT JOIN Live_Session_To_Entity_Mappings LSEM on LSEM.Entity_Id = BS.Module_SessionRecord_Id
		Where 
		LSEM.Live_Session_Provider_Type is null or LSEM.Live_Session_Provider_Type <> @MS_TEAMS_D
END

-------Insertion for MS-Teams(D)-------------------

INSERT INTO #filterBatches
SELECT 
	#totalModuleBatches.batchName,
	BS.Session_Name,
	  CASE 
		WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_Start_Date
		ELSE #totalModuleBatches.batchStartDate 
	 END,
	  CASE 
		WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_End_Date
		ELSE #totalModuleBatches.batchEndDate 
	 END,
	 #totalModuleBatches.batchId,
	 BS.Module_SessionRecord_Id,
	 M.Module_Name,
	 M.Module_ID,
	 S.Skill_ID,
	 S.Skill_Name,
	 P.Program_Id,
	 P.Program_Name,
	 1,
	 CASE 
		WHEN JSON_VALUE(Mapping_Meta_Data,'$.meetingEndTime') IS NULL THEN 0
		ELSE 1
	END,
	1,
	1,
	CASE 
	  WHEN  createdBy = @userId AND 
			CAST(ISNULL(JSON_VALUE(BS.Session_metadata ,'$.status'),0) as INT) = 2  AND 
			CAST(SWITCHOFFSET(BS.Session_End_Date,@timezoneOffsetInMins) AS DATE) = CAST(@startDate AS DATE) AND 
			SWITCHOFFSET(BS.Session_End_Date,@timezoneOffsetInMins) <= DATEADD(HOUR, -1, GETUTCDATE())
			THEN 1
		    ELSE 0
    END
FROM #totalModuleBatches
JOIN Modules M on M.Module_ID = #totalModuleBatches.moduleId
JOIN Skills S on S.Skill_ID = M.Skill_ID  
JOIN Programs P on P.Program_Id = S.Program_Id
JOIN Batch_Sessions BS on #totalModuleBatches.batchId = BS.Batch_id
JOIN Live_Session_To_Entity_Mappings LSEM on LSEM.Entity_Id = BS.Module_SessionRecord_Id
Where 
LSEM.Live_Session_Provider_Type = @MS_TEAMS_D 




IF(@fetchOnlyMSD = 0)
 BEGIN

 
	Select Count(1) From #filterBatches
	WHERE  CAST(SWITCHOFFSET(startDate,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
	AND  CAST(SWITCHOFFSET(endDate,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
	AND isMSTeamsD = 1 AND isAlreadySync = 0 AND isMSDSyncAvailable = 1

	Select * From #filterBatches
	WHERE  CAST(SWITCHOFFSET(startDate,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
	AND  CAST(SWITCHOFFSET(endDate,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
	ORDER BY startDate asc
	OFFSET @offset ROWS FETCH NEXT @limit ROWS ONLY
 END
ELSE
 BEGIN
	Select * From #filterBatches
	WHERE  CAST(SWITCHOFFSET(startDate,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
	AND  CAST(SWITCHOFFSET(endDate,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
	AND isAlreadySync = 0 AND isMSDSyncAvailable = 1
	ORDER BY startDate asc
	OFFSET 0 ROWS FETCH NEXT 50 ROWS ONLY
 END

END
 
GO
---- End of Script 8


CREATE OR ALTER TRIGGER [TrgAfterUpdate_Users] ON [dbo].[Users]
FOR UPDATE  
AS  

INSERT INTO Users_Status_Log
(
User_Id,
Old_User_Status,
New_User_Status,
Changed_On,
Updated_On
)
select
inserted.User_Id,
deleted.User_Status,
inserted.User_Status,
GETUTCDATE(),
GETUTCDATE()
from inserted
INNER JOIN deleted on inserted.User_Id = deleted.User_Id
where inserted.User_Status <> deleted.User_Status

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

IF (('true' <> @ColumnEncrytpionEnabled) AND (select cast(JSON_VALUE(Setting_Value,'$.maskInActiveUsers') as BIT) from Application_Settings where Setting_Id = 41) = 1)
	BEGIN
		DROP TABLE IF EXISTS #tblUserIds
		CREATE TABLE #tblUserIds
			(
				User_Id INT
			)

		INSERT INTO #tblUserIds
		SELECT
		User_Id
		FROM inserted
		WHERE User_Status = 2

		DECLARE @Query AS NVARCHAR (MAX);
		SET @Query = 'Update
		Users
		SET 
		First_Name = dbo.MaskString(First_Name,''X'', DEFAULT),
		Last_Name = dbo.MaskString(Last_Name,''X'', DEFAULT),
		Email = dbo.MaskString(Email,''X'', DEFAULT),
		Mobile_Number = dbo.MaskString(Mobile_Number,''X'', 1)
		WHERE User_Id IN
			(
				SELECT
				User_Id
				FROM #tblUserIds
			)';
		EXECUTE (@Query);
	END


GO

ALTER TABLE [dbo].[Users] ENABLE TRIGGER [TrgAfterUpdate_Users]
GO
---- End of Script 9


DROP VIEW IF EXISTS [dbo].[Content_Collections_View]
GO
---- End of Script 10


IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'uz')
BEGIN
	PRINT N'o''zbek Uzbek as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('uz', N'o''zbek Uzbek')
END
ELSE
	PRINT N'o''zbek Uzbek ALREADY ADDED as a language on Disprz'
GO
---- End of Script 11


GO

-- Update Template_Name column in Certificate_Designs table
UPDATE Certificate_Designs
SET Template_Name = CONCAT('Certificate Template ', Template_Id);

GO

-- Update Template_Name column in Certificate_Designs_DELETED table
UPDATE Certificate_Designs_DELETED
SET Template_Name = CONCAT('Certificate Template ', Template_Id)

GO
---- End of Script 12


SET IDENTITY_INSERT Constants_Notification_Types ON
GO
IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 79 AND Notification_Type_Name ='CAREER_PROGRESSION_REQUEST' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(79,'CAREER_PROGRESSION_REQUEST',N'{0} has requested for career-based upskilling for the role "{1}"',null,null,0,'Manager receives a request for career upskilling from their reportee')
END

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 80 AND Notification_Type_Name ='CAREER_PROGRESSION_APPROVAL' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(80,'CAREER_PROGRESSION_APPROVAL',N'Your career-based upskilling request has been approved.',null,null,0,'Learner receives an approval notification for their career upskilling request')
END

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 81 AND Notification_Type_Name ='CAREER_PROGRESSION_REJECTION' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(81,'CAREER_PROGRESSION_REJECTION',N'Your career-based upskilling request has been rejected.	',null,null,0,'Learner receives a rejection notification of their career upskilling request')
END

SET IDENTITY_INSERT Constants_Notification_Types OFF
GO

---- End of Script 13

SET IDENTITY_INSERT Constants_Notification_Types ON
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 77)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES (77,'ILT_BULK_UPLOAD_ERROR','We were unable to process your file due to one or more errors. No Classroom Modules have been created from this file. Please download the excel to find & correct the errors.',
NULL,NULL,1,'When there are errors in the uploaded excel for bulk {term_classroom_module_1} creation')
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 78)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES (78,'ILT_BULK_UPLOAD_SUCCESS','All the uploaded {term_classroom_module_n} have been successfully created!',
NULL,NULL,1,'When bulk {term_classroom_module_1} creation is completed')
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 82)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES (82,'ILT_USER_BULK_UPLOAD_ERROR','We were unable to process your file due to one or more errors. No learners were mapped to classroom modules. Please download the excel to find & correct the errors.',
NULL,NULL,1,'When there are errors in the uploaded excel for bulk {term_classroom_module_1} user map')
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 83)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES (83,'ILT_USER_BULK_BULK_UPLOAD_SUCCESS','All the learners are mapped to the respective batches successfully!',
NULL,NULL,1,'When bulk {term_classroom_module_1} user map is completed')
END
GO


SET IDENTITY_INSERT Constants_Notification_Types OFF
GO



--End of script 14
