IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.ojtConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.ojtConfiguration', 
		JSON_QUERY(N'{ "otpEnabled": true ,"otpValidity": 3, "otpDigits": 4 ,"isEnabled": false ,"ojtWebUrl": "https://ojt-mfe.disprz.com" }')
	)
	WHERE Setting_Id = 42;
END

GO
