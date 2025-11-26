IF(SELECT JSON_Value(setting_value, '$.selfpacedModuleConfig.isNewTimeSpentReportEnabled') FROM application_settings WHERE setting_id = 44) IS NULL
BEGIN
	UPDATE application_settings 
		SET setting_value = JSON_MODIFY(setting_Value, '$.selfpacedModuleConfig.isNewTimeSpentReportEnabled', cast(0 as bit))
		WHERE setting_id = 44
END
GO
