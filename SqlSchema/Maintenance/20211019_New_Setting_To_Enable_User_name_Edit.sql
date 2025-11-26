Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.allowUserNameModification',CAST(1 AS BIT)) WHERE Setting_Id = 41
GO