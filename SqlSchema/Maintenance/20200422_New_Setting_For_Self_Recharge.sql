Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.selfRechargeAllowed',CAST(0 AS BIT)) where Setting_Id = 46
GO