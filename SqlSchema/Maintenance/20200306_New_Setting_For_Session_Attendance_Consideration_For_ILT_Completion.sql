-- Add new setting to enable all session attendance should be marked to make the batch completion
IF (Select JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') from Application_Settings where Setting_Id = 44) IS NULL
BEGIN
Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion',CAST(0 AS BIT)) where Setting_Id = 44
END 
GO