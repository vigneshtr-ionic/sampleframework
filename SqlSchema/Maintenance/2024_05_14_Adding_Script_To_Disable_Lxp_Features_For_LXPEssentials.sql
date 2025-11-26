-- ;WITH widgets AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
--     WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'learningProgressIndicator'
--     ORDER BY JSON_VALUE(w.value, '$.componentId')
-- )
-- UPDATE widgets
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].isSkillAssessmentCompletionEnabled', CAST(0 AS BIT))
-- GO

-- ;WITH widgets AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
--     WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'myReportees'
--     ORDER BY JSON_VALUE(w.value, '$.componentId')
-- )
-- UPDATE widgets
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].showRoleScore', CAST(0 AS BIT))
-- GO

-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.careerProgressionConfiguration.isEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO

-- ;WITH widgets AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
--     WHERE Setting_Id = 34 AND JSON_VALUE(w.value, '$.componentId') = 'personalizedSkillsView'
--     ORDER BY JSON_VALUE(w.value, '$.componentId')
-- )
-- UPDATE widgets
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + widgets.[key] + '].isRoleScoreAnalyticsEnabled', CAST(0 AS BIT))
-- GO

-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.webEntitlements.isAdaptiveJourneyEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 33
-- GO


-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.skillAssessmentConfiguration.isEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO

-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.performanceVsPotentialConfiguration.isEnabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO


-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.skillimpactdashboard.enabled', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO


-- UPDATE Application_Settings
-- SET Setting_value = JSON_MODIFY(Setting_Value, '$.peopleEvaluationConfiguration.allowSkillBasedFeebackCreation', CAST(0 AS BIT))
-- WHERE Setting_Id = 42
-- GO

-- ;WITH adminReports AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') a
--     WHERE Setting_Id = 48 AND JSON_VALUE(a.value, '$.reportId') = 'skillscoreheatmap'
-- )
-- UPDATE adminReports
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.adminReportItems[' + adminReports.[key] + '].enabled', CAST(0 AS BIT))
-- GO

-- ;WITH adminReports AS
-- (
--     SELECT 
--         TOP 1
--         *
--     FROM Application_Settings
--     CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') a
--     WHERE Setting_Id = 48 AND JSON_VALUE(a.value, '$.reportId') = 'personalizedJourneyReport'
-- )
-- UPDATE adminReports
-- SET Setting_Value = JSON_MODIFY(Setting_Value, '$.adminReportItems[' + adminReports.[key] + '].enabled', CAST(0 AS BIT))
-- GO
