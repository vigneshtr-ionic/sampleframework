DECLARE @moduleIds NVARCHAR(MAX) = @moduleIdJSON 
CREATE TABLE #tblModuleIds
(
    moduleId INT
)
INSERT INTO
    #tblModuleIds 
SELECT
    VALUE
FROM
    OPENJSON(@moduleIds)
SELECT
    attValue.Module_Id AS moduleId,
    attValue.Attribute_Id AS attributeId,
    attDef.Attribute_Name AS attributeName,
    attValue.Attribute_Value AS attributeValue
FROM
    Module_Attribute_Values attValue
    JOIN Module_Attribute_Definitions attDef ON attDef.Attribute_Id = attValue.Attribute_Id
    JOIN #tblModuleIds tbl on tbl.moduleId = attValue.Module_Id