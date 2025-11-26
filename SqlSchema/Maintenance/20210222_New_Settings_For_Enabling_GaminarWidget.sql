Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.enableGameinarWidget',CAST(0 AS BIT)) Where Setting_Id = 42
GO