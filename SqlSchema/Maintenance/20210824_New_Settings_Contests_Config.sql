IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.contestsConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for Contest and Badges under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.contestsConfiguration', 
		JSON_QUERY(N'{ "enabled":false ,"contestsWebUrl": "https://contest-mfe.disprz.com/" }')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for Contest and Badges already present under Setting_Id = 42';
GO