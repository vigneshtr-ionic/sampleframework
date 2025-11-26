IF (SELECT CAST(JSON_QUERY(setting_value, '$.webEntitlements.quizV2Config') AS NVARCHAR(100)) FROM application_settings WHERE setting_id = 33) IS NULL
BEGIN
UPDATE application_settings
	SET setting_Value = JSON_MODIFY(setting_Value, '$.webEntitlements.quizV2Config', 
		(JSON_QUERY(N'{ "isEnabled": false }'))
	) FROM application_settings where setting_id = 33
END
GO