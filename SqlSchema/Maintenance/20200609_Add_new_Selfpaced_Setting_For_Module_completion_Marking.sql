Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.selfpacedModuleConfig.trainerCanMarkCompletion',CAST(0 as BIT)) where Setting_Id = 44
GO