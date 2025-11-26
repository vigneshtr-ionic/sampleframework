SELECT 
    CASE 
        WHEN EXISTS (
            SELECT 1
            FROM KPI_Cohorts_UDF_Mapping
            WHERE Field_Id = @fieldId
              AND (@listItemId IS NULL OR List_Item_Id = @listItemId)
        ) THEN true
        ELSE false
    END AS isExists;