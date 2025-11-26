UPDATE Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.contentLanguages',JSON_QUERY('[]')) where Setting_Id = 42
GO

