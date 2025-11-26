UPDATE Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.enableHybridClassroom',CAST(0 AS BIT)) WHERE Setting_Id = 42
GO