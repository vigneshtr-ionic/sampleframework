WITH tblFieldIds AS (
    SELECT json_array_elements_text(@jsonFieldIds::json)::int AS fieldId
)

SELECT 
    Field_Id AS fieldId,
    List_Item_Id AS listItemId,
    List_Item_Value AS listItemValue,
    List_Item_Condition AS listItemCondition
FROM
    User_Defined_Fields_List_Master UDFLM
JOIN 
    tblFieldIds ON tblFieldIds.fieldId = UDFLM.Field_Id;
