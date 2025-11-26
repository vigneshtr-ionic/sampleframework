UPDATE Application_Settings
SET Setting_value=JSON_MODIFY(Setting_value,'$.liveModuleConfig.enabled',Cast(1 as bit))
WHERE  Setting_Id = 44
GO

