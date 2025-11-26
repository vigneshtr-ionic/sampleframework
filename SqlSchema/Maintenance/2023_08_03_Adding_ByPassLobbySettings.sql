UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.liveModuleConfig.isByPassLobbyEnabled',CAST(0 as BIT))
WHERE Setting_Id = 44
GO
