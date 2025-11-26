SELECT
    Organisation_Meta_Data_Definitions.Field_ID AS fieldId,
    Field_Name AS fieldName,
    Field_Type AS fieldType,
    fieldValue,
    List_Item_Value AS fieldText
FROM
    Organisation_Meta_Data_Definitions
LEFT JOIN
    OPENJSON(@udfDetailsJson) WITH (
        fieldId INT '$.fieldId',
        fieldValue NVARCHAR(250) '$.fieldValue'
    ) AS inputUdf
    ON Organisation_Meta_Data_Definitions.Field_ID = inputUdf.fieldId
LEFT JOIN
    User_Defined_Fields_List_Master
    ON Organisation_Meta_Data_Definitions.Field_ID = User_Defined_Fields_List_Master.Field_Id
    AND inputUdf.fieldValue = CAST(User_Defined_Fields_List_Master.List_Item_Id AS NVARCHAR(10));
