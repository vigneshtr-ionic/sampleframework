WITH wdgt as
(
 SELECT * FROM Application_Settings
 CROSS APPLY openJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
 WHERE Setting_Id = 34
 AND JSON_VALUE(w.value, '$.componentId') = 'personalizedSkillsView'
)

 Update wdgt SET 
 Setting_Value = JSON_MODIFY(Setting_Value , '$.learnerLandingPage.default.widgets[' + wdgt.[key] + '].disableSkillAssessments', CAST(0 AS BIT)) where Setting_Id= 34

 GO

