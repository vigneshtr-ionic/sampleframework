Update Application_Settings SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.autoTranslateForContent',CAST(0 as BIT)) WHERE Setting_Id = 42
GO