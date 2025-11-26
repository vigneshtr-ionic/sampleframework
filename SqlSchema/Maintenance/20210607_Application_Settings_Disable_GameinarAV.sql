update application_settings set setting_value = JSON_MODIFY(Setting_Value, '$.liveModuleConfig.disableGameinarAV',  CAST(1 as BIT)) where setting_id = 44

GO