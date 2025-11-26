
update Application_Settings
set Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTable.selfPacedModuleSurveySubmission', 0)
where setting_Id = 18

update Application_Settings
set Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTable.classroomModuleSurveySubmission', 0)
where setting_Id = 18

GO