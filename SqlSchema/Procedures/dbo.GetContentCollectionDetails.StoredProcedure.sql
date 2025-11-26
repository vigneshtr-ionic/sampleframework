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
