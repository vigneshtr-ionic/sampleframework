IF EXISTS(SELECT 1 FROM Application_settings WHERE Setting_Id = 49)
	DELETE FROM Application_settings WHERE Setting_Id = 49

GO

--Adding values for learningProgressIndicator isCertificateEarnedEnabled = "true", isCurrentUserRankEnabled = "true",
--isLearnerAnalyticsEnabled = "true", isModuleAnalyticsEnabled = "true", isSkillAnalyticsEnabled = "true"

WITH cte AS (
	SELECT *
	FROM Application_Settings
	CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') s
	WHERE Setting_Id = 34
	AND JSON_VALUE(s.value, '$.componentId') IN ('learningProgressIndicator')
)

UPDATE cte
SET Setting_Value = JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(Setting_Value, 
'$.learnerLandingPage.default.widgets[' + cte.[key] + '].isCertificateEarnedEnabled', CAST(1 as BIT)),
'$.learnerLandingPage.default.widgets[' + cte.[key] + '].isCurrentUserRankEnabled', CAST(1 as BIT)),
'$.learnerLandingPage.default.widgets[' + cte.[key] + '].isLearnerAnalyticsEnabled', CAST(1 as BIT)),
'$.learnerLandingPage.default.widgets[' + cte.[key] + '].isModuleAnalyticsEnabled', CAST(1 as BIT)),
'$.learnerLandingPage.default.widgets[' + cte.[key] + '].isSkillAnalyticsEnabled', CAST(1 as BIT))

GO