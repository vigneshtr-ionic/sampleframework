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