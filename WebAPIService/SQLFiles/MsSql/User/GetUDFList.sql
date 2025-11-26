CREATE TABLE #tblFieldIds
(
    fieldId INT
)

INSERT INTO #tblFieldIds
    SELECT VALUE FROM OPENJSON(@jsonFieldIds)

SELECT 
    Field_Id AS fieldId,
    List_Item_Id AS listItemId,
    List_Item_Value AS listItemValue,
    List_Item_Condition AS listItemCondition
FROM
    User_Defined_Fields_List_Master UDFLM
    JOIN #tblFieldIds on #tblFieldIds.fieldId = UDFLM.Field_Id