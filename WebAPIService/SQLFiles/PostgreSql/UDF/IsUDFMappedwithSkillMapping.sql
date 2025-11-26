SELECT 
    CASE 
        WHEN EXISTS (
            SELECT 1
            FROM UDFS_Mapping_Field_Value_Associations
            WHERE Field_Id = @fieldId
        ) THEN TRUE
        ELSE FALSE
    END AS isUdfMapped;