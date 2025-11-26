-- New App Setting for KPI Management under System Settings JSON - Setting 42
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.kpiConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for KPI Management under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.kpiConfiguration', 
		JSON_QUERY(N'{ "kpiWebUrl": "https://kpimanagementweb.azurewebsites.net/" }')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for KPI Management already present under Setting_Id = 42';
GO