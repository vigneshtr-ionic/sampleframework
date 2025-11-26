

IF(SELECT JSON_Value(setting_value, '$.webEntitlements.isNewLearnerLandingPageEnabled') FROM application_settings WHERE setting_id = 33) IS NULL
BEGIN
	UPDATE application_settings 
		SET setting_value = JSON_MODIFY(setting_Value, '$.webEntitlements.isNewLearnerLandingPageEnabled', cast(0 as bit))
		WHERE setting_id = 33
END
GO
---- End of Script 1
