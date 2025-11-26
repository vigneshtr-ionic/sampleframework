IF(	
	SELECT 
		JSON_Value(setting_value, '$.webEntitlements.preferredExportUDFLimit') 
	FROM application_settings 
	WHERE setting_id = 33) IS NULL
BEGIN
	UPDATE application_settings 
	SET setting_value = JSON_MODIFY(setting_Value, '$.webEntitlements.preferredExportUDFLimit', 15)
	WHERE setting_id = 33
END
GO