DECLARE @isSKillAssessmentCompEnabled BIT = (
    SELECT 
        1
    FROM application_settings 
    CROSS APPLY openjson(JSON_QUERY(setting_value, '$.clientProducts'))
    WHERE Setting_Id = 42 AND [value] = 'lxppro'
);

;WITH widgets AS
(
    SELECT 
        TOP 1
        *
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
    WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'learningProgressIndicator'
    ORDER BY JSON_VALUE(w.value, '$.componentId')
)
UPDATE widgets
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].isSkillAssessmentCompletionEnabled', @isSKillAssessmentCompEnabled)
GO

UPDATE Application_Settings
SET Setting_value = JSON_MODIFY(Setting_Value, '$.peopleEvaluationConfiguration.allowSkillBasedFeebackCreation', dbo.IsLxpClient())
WHERE Setting_Id = 42
GO

;WITH widgets AS
(
    SELECT 
        TOP 1
        *
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
    WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'myReportees'
    ORDER BY JSON_VALUE(w.value, '$.componentId')
)
UPDATE widgets
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].showRoleScore', CAST(1 AS BIT))
GO