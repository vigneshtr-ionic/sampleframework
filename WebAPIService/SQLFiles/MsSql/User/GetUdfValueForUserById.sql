SELECT
    omd.Field_ID as fieldId,
    omd.Field_Type as fieldType,
    omd.Field_Name as fieldName,
    CASE 
        -- For sensitive fields with type "string", get the sensitive value
        WHEN omd.Is_Sensitive = 1 AND LOWER(omd.Field_Type) = 'string' THEN
            ( 
				select Field_Value 
				from User_Sensitive_Meta_Data usmd
				where usmd.User_Id = @userId and usmd.Field_Id = omd.Field_ID 
			)
        
        -- For other sensitive field types, join with User_Sensitive_Meta_Data and List_Master
        WHEN omd.Is_Sensitive = 1 AND LOWER(omd.Field_Type) != 'string' THEN
            (
                SELECT Top 1 udflm.List_Item_Value
                FROM User_Sensitive_Meta_Data usm
                LEFT JOIN User_Defined_Fields_List_Master udflm
                    ON usm.Field_Value = CAST(udflm.List_Item_Id AS VARCHAR)
                WHERE usm.User_Id = @userId
                  AND usm.Field_Id = omd.Field_ID
            )
        WHEN omd.Is_Sensitive = 0 and LOWER(omd.Field_Type) = 'string' THEN
			( 
				select Field_Value 
				from User_Meta_Data usmd
				where usmd.User_Id = @userId and usmd.Field_Id = omd.Field_ID 
			)
		ELSE
			(
                SELECT Top 1 udflm.List_Item_Value
                FROM User_Meta_Data usm
                LEFT JOIN User_Defined_Fields_List_Master udflm
                    ON usm.Field_Value = CAST(udflm.List_Item_Id AS VARCHAR)
                WHERE usm.User_Id = @userId
                  AND usm.Field_Id = omd.Field_ID
            )
    END as fieldValue
FROM Organisation_Meta_Data_Definitions_Collection omd
LEFT JOIN User_Meta_Data udf
    ON udf.Field_Id = omd.Field_ID AND udf.User_Id = @userId
LEFT JOIN User_Sensitive_Meta_Data usm
    ON usm.Field_Id = omd.Field_ID AND usm.User_Id = @userId
WHERE (@toIncludeSensitiveFields = 1 OR omd.Is_Sensitive = 0)