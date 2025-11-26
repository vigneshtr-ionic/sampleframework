SELECT 
    CASE 
        WHEN EXISTS (
            SELECT 1
            FROM UDFS_Mapping_Field_Value_Associations
            WHERE Field_Id = @fieldId
        ) THEN CAST(1 AS BIT)
        ELSE CAST(0 AS BIT)
    END AS isUdfMapped;