update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.userNameEncoded',cast(0 as bit)) where Setting_Id = 41

GO