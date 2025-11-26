IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.kpiConfiguration') AS NVARCHAR(MAX)) FROM Application_settings WHERE Setting_Id = 42) IS NOT NULL
	BEGIN
		UPDATE Application_Settings
		SET Setting_value = JSON_MODIFY(setting_value,'$.kpiConfiguration.reporteeFetchLevel',0)
		WHERE Setting_id=42
	END
GO
