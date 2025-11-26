UPDATE Application_Settings SET Setting_Value = JSON_MODIFY(Setting_Value, '$.authRefExpiry', 0) WHERE setting_Id = 41
GO



