IF(SELECT JSON_Value(setting_value, '$.selfpacedModuleConfig.interactiveTabSwitchThresholdSec') FROM application_settings WHERE setting_id = 44) IS NULL
BEGIN
	UPDATE application_settings 
		SET setting_value = JSON_MODIFY(setting_Value, '$.selfpacedModuleConfig.interactiveTabSwitchThresholdSec', cast(0 as int))
		WHERE setting_id = 44
END
GO
