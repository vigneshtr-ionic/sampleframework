declare @artifactCommentsEnabled BIT;
SET @artifactCommentsEnabled = isnull((select cast(JSON_VALUE(Setting_Value,'$.artifactModuleConfig.enableComments') as bit) from Application_Settings where Setting_Id = 44), cast(1 as bit))

UPDATE Application_Settings
SET Setting_value=JSON_MODIFY(Setting_value,'$.artifactModuleConfig.enableComments',@artifactCommentsEnabled)
WHERE  Setting_Id = 44
GO