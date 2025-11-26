IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.selfpacedModuleConfig') AS NVARCHAR(MAX)) FROM Application_settings WHERE Setting_Id = 44) IS NOT NULL
	BEGIN
		Update Application_Settings
		SET Setting_Value = JSON_MODIFY(Setting_Value,'$.selfpacedModuleConfig.isInteractivePPTFeatureBeta',CAST(1 AS BIT))
		WHERE Setting_Id = 44
	END
GO