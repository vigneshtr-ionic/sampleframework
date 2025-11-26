WITH cteModuleIds AS (
    SELECT
        value::int AS moduleId
    FROM
        json_array_elements_text(@moduleIdJSON::json)
)
SELECT
    attValue.Module_Id AS moduleId,
    attValue.Attribute_Id AS attributeId,
    attDef.Attribute_Name AS attributeName,
    attValue.Attribute_Value AS attributeValue
FROM
    Module_Attribute_Values attValue
    JOIN Module_Attribute_Definitions attDef ON attDef.Attribute_Id = attValue.Attribute_Id
    JOIN cteModuleIds tbl ON tbl.moduleId = attValue.Module_Id;