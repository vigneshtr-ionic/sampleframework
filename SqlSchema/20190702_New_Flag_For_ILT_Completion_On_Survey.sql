update Application_Settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.classroomModuleConfig.completionOnlyOnSurveySubmission', CAST(0 AS BIT))
where setting_Id = 44

GO