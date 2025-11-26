/****** Object:  StoredProcedure [dbo].[BulkInsertUserDefinedFieldsFromJsonInput]    Script Date: 20-02-2025 12:57:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[BulkInsertUserDefinedFieldsFromJsonInput]
    @userIds NVARCHAR(MAX),  -- Accepts a list of user IDs (including 0 for creation)
    @inputJson NVARCHAR(MAX) -- JSON input containing user-defined fields
AS
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Temporary table to store UDF details
        CREATE TABLE #tblUdfDetails
        (
            userId INT,
            userName NVARCHAR(300),  
            fieldId INT,
            fieldName NVARCHAR(300),
            fieldType NVARCHAR(100),
            fieldValue NVARCHAR(300),
            listItemId NVARCHAR(300),
            fieldText NVARCHAR(300)
        );

        -- Temporary table for storing inserted list item IDs
        CREATE TABLE #insertedListItemIds
        (
            fieldId INT,
            listItemId INT,
            listItemValue NVARCHAR(1000)
        );

        -- Temporary table for fetching existing UDF values for given userIds
        CREATE TABLE #tblUserUdfs
        (
            fieldId INT,
            fieldName NVARCHAR(300),
            fieldValue NVARCHAR(300),
            fieldType NVARCHAR(100),
            userId INT
        );

        -- Fetch existing UDF values for provided userIds
        INSERT INTO #tblUserUdfs
        EXEC GetUserUdfDetails @userIds;

        -- Parse JSON input and insert UDF details
        INSERT INTO #tblUdfDetails (userId, userName, fieldId, fieldName, fieldType, fieldValue, listItemId)
        SELECT 
            j.[userId],  
            j.[userName],  
            omdd.Field_Id, 
            f.fieldName, 
            omdd.Field_Type, 
            f.fieldValue,
            CASE 
                WHEN ISNULL(f.fieldValue, '') = '' THEN ''
                WHEN omdd.Field_Type = 'List' THEN CAST(udflm.List_Item_Id AS NVARCHAR(300))
                ELSE NULL
            END
        FROM OPENJSON(@InputJson)
		WITH (
		    userId INT '$.userId',
		    userName NVARCHAR(255) '$.userName',
		    organizationMetaFields NVARCHAR(MAX) AS JSON
		) AS j
		CROSS APPLY OPENJSON(j.organizationMetaFields)
        WITH 
        (
            fieldId INT '$.fieldId',
            fieldName NVARCHAR(300) '$.fieldName',
            fieldType NVARCHAR(300) '$.fieldType',
            fieldValue NVARCHAR(300) '$.fieldValue'
        ) AS f
        LEFT JOIN Organisation_Meta_Data_Definitions omdd
            ON omdd.Field_ID = f.fieldId 
            OR RTRIM(LTRIM(omdd.Field_Name)) = RTRIM(LTRIM(f.fieldName))
        LEFT JOIN User_Defined_Fields_List_Master udflm
            ON udflm.Field_Id = omdd.Field_Id 
            AND RTRIM(LTRIM(udflm.List_Item_Value)) = RTRIM(LTRIM(f.fieldValue))
            AND omdd.Field_Type = 'List';

        -- Validate UDF details, raise error if any fieldId is NULL
        IF EXISTS (SELECT 1 FROM #tblUdfDetails WHERE fieldId IS NULL)
        BEGIN
            RAISERROR ('User defined field doesn''t exist', 11, -1);
        END;


        -- Insert missing List Item IDs
        BEGIN TRY
			INSERT INTO User_Defined_Fields_List_Master (Field_ID, List_Item_Value, Updated_On)
				SELECT DISTINCT fieldId, RTRIM(LTRIM(fieldValue)), GETUTCDATE()
				FROM #tblUdfDetails AS src
				WHERE fieldType = 'List' 
				AND listItemId IS NULL
				AND NOT EXISTS (
					SELECT 1 FROM User_Defined_Fields_List_Master AS target 
					WHERE target.Field_ID = src.fieldId 
					AND target.List_Item_Value = RTRIM(LTRIM(src.fieldValue))
				);
		END TRY
		BEGIN CATCH 
            -- Ignore duplicate key insertion error
			IF ERROR_NUMBER() NOT IN (2601, 2627)
				THROW;
		END CATCH

        -- Update UDF details with new List Item IDs
        UPDATE #tblUdfDetails
        SET listItemId = ulm.List_Item_Id,
            fieldText = ulm.List_Item_Value
        FROM #tblUdfDetails udf
        INNER JOIN User_Defined_Fields_List_Master ulm
        ON udf.fieldId = ulm.Field_ID 
        AND RTRIM(LTRIM(udf.fieldValue)) = ulm.List_Item_Value
        WHERE udf.listItemId IS NULL;


         --Return final UDF details as JSON
        SELECT 
            u.userId,
            u.userName,
            (
                SELECT 
                    o.Field_ID AS fieldId,
                    o.Field_Name AS fieldName,
                    o.Field_Type AS fieldType,
                    ISNULL(
                        CASE 
                            WHEN o.Field_Type = 'String' THEN 
                                ISNULL(
                                    (SELECT TOP 1 fieldValue 
                                     FROM #tblUdfDetails d 
                                     WHERE d.fieldId = o.Field_Id 
                                     AND ( (u.userId > 0 AND d.userId = u.userId) 
                                            OR (ISNULL(u.userId, 0) = 0 AND d.userName = u.userName) )
                                    ),
                                    (SELECT TOP 1 fieldValue 
                                     FROM #tblUserUdfs udfs 
                                     WHERE udfs.fieldId = o.Field_ID 
                                     AND ( (u.userId > 0 AND udfs.userId = u.userId) 
                                            OR (ISNULL(u.userId, 0) = 0 AND udfs.userId = u.userId) )
                                    )
                                )
                            ELSE 
                                ISNULL(
                                    (SELECT TOP 1 listItemId 
                                     FROM #tblUdfDetails d 
                                     WHERE d.fieldId = o.Field_Id 
                                     AND ( (u.userId > 0 AND d.userId = u.userId) 
                                            OR (ISNULL(u.userId, 0) = 0 AND d.userName = u.userName) )
                                    ),
                                    (SELECT TOP 1 List_Item_Id 
                                     FROM User_Defined_Fields_List_Master udfm
                                     INNER JOIN #tblUserUdfs udfs 
                                     ON udfm.Field_Id = udfs.fieldId 
                                     AND udfm.List_Item_Value = udfs.fieldValue
                                     WHERE udfs.fieldId = o.Field_ID 
                                     AND ( (u.userId > 0 AND udfs.userId = u.userId) 
                                            OR (ISNULL(u.userId, 0) = 0 AND udfs.userId = u.userId) )
                                    )
                                )
                        END, ''
                    ) AS fieldValue,
                    ISNULL(
                        (SELECT TOP 1 fieldValue 
                         FROM #tblUserUdfs udfs 
                         WHERE udfs.fieldId = o.Field_ID 
                         AND ( (u.userId > 0 AND udfs.userId = u.userId) 
                                OR (ISNULL(u.userId, 0) = 0 AND udfs.userId = u.userId) )
                        ), ''
                    ) AS fieldText, 
                    o.Is_Mandatory AS isMandatory
                FROM Organisation_Meta_Data_Definitions o
                LEFT JOIN #tblUdfDetails d 
                    ON o.Field_ID = d.fieldId 
                    AND ( (u.userId > 0 AND d.userId = u.userId) 
                          OR (ISNULL(u.userId, 0) = 0 AND d.userName = u.userName) )
        LEFT JOIN #tblUserUdfs udfs ON o.Field_ID = udfs.fieldId AND udfs.userId = u.userId
                WHERE o.Field_ID IS NOT NULL
                FOR JSON PATH
            ) AS organizationMetaFields
        FROM #tblUdfDetails u
        GROUP BY u.userId, u.userName;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF (@@TRANCOUNT > 0)
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
