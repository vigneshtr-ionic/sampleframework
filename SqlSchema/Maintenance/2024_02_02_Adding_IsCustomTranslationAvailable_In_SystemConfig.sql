IF (SELECT CAST(JSON_VALUE(Setting_Value, '$.clientDefaults.isCustomTranslationAvailable') AS BIT) FROM Application_settings WHERE Setting_Id = 42) IS NULL
    BEGIN
		UPDATE Application_Settings 
			SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.isCustomTranslationAvailable',CAST(0 AS BIT)) 
			WHERE Setting_Id = 42
    END
GO
