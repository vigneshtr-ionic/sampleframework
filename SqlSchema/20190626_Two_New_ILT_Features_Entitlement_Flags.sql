update Application_Settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.classroomModuleConfig.enableSessionsForBatches', CAST(0 AS BIT)) 
where Setting_Id = 44

update Application_Settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.classroomModuleConfig.enableMultiBatchesImport', CAST(0 AS BIT)) 
where Setting_Id = 44

GO