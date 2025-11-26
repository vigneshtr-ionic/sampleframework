SELECT
    Organisation_Meta_Data_Definitions.Field_ID AS fieldId,
    Field_Name AS fieldName,
    Field_Type AS fieldType,
    inputUdf.fieldValue,
    List_Item_Value AS fieldText
FROM
    Organisation_Meta_Data_Definitions
LEFT JOIN LATERAL (
    SELECT 
        (inputUdf ->> 'fieldId')::int AS fieldId,
        inputUdf ->> 'fieldValue' AS fieldValue
    FROM 
        jsonb_array_elements(CAST(@udfDetailsJson AS jsonb)) AS inputUdf 
) AS inputUdf ON Organisation_Meta_Data_Definitions.Field_ID = inputUdf.fieldId
LEFT JOIN User_Defined_Fields_List_Master ON Organisation_Meta_Data_Definitions.Field_ID = User_Defined_Fields_List_Master.Field_Id
    AND inputUdf.fieldValue::TEXT = CAST(User_Defined_Fields_List_Master.List_Item_Id AS VARCHAR(10));
