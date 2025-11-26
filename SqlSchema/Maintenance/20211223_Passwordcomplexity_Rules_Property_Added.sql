Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.passwordComplexityRules',JSON_QUERY('[]')) Where Setting_Id = 41
GO