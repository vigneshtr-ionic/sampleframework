-- New App Setting for Report Builder under System Settings JSON - Setting 42
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.reportBuilderConfiguration') AS NVARCHAR(max)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for Report Builder under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.reportBuilderConfiguration', 
		JSON_QUERY(N'{ "webUrl": "", "apiUrl": "", "isEnabled": false, "apiKey": null }')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for Report Builder already present under Setting_Id = 42';
GO
