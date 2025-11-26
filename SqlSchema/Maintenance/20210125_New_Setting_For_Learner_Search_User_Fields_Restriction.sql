UPDATE Application_Settings SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.restrictedUserFields',JSON_QUERY('[]')) WHERE Setting_Id = 42
GO