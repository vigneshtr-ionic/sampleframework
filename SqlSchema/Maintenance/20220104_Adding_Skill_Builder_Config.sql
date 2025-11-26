IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.skillBuilderConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.skillBuilderConfiguration', 
		JSON_QUERY(N'{ "enabled":false}')
	)
	WHERE Setting_Id = 42;
END