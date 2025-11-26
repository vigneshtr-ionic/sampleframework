SELECT 
    CASE 
        WHEN EXISTS (
            SELECT 1
            FROM User_Meta_Data
            WHERE Field_Id = @fieldId
              AND Field_Value = @fieldValue
        ) THEN TRUE
        ELSE FALSE
    END AS isListItemUsed;