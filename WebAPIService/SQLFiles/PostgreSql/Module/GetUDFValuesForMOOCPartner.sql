
WITH var AS (
	SELECT 6 AS CONTENT_PROVIDER_PERMISSIONS_CONTEXT_TYPE
)

SELECT
    DISTINCT eudfa.Field_Id AS fieldId,
    omdd.Field_Name AS fieldName,
    eudfa.List_Item_Id AS listItemId,
    udflm.List_Item_Value AS listItemValue
FROM
    Content_Provider_Permissions cpp
    JOIN Entity_User_Defined_Field_Associations eudfa ON cpp.Rule_Id = eudfa.Context_Id
    JOIN Organisation_Meta_Data_Definitions omdd ON omdd.Field_ID = eudfa.Field_Id
    JOIN User_Defined_Fields_List_Master udflm ON udflm.Field_ID = omdd.Field_Id
    AND udflm.List_Item_Id = eudfa.List_Item_Id
WHERE
    eudfa.Context_Type = (SELECT CONTENT_PROVIDER_PERMISSIONS_CONTEXT_TYPE FROM var)
    AND @moocPartnerId IN (
       SELECT
			value
			FROM
			jsonb_array_elements_text(CPP.Mooc_Access::JSONB -> 'providerIds') AS value
    )