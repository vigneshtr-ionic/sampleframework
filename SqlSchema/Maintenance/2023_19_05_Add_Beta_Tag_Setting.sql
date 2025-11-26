IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.teamsConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.teamsConfiguration', 
		JSON_QUERY(N'{ "isBeta": true }')
	)
	WHERE Setting_Id = 42;
END

GO
