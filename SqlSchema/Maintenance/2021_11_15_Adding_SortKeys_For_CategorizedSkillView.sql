-- Values for SkillCity sortOrder = "score",showProgramScore = "true", preventSkillCardToggling = "true"

WITH cte AS (
	SELECT *
	FROM Application_Settings
	CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') s
	WHERE Setting_Id = 34
	AND JSON_VALUE(s.value, '$.componentId') in ('categorizedSkillsView', 'skillsView')
)
UPDATE cte
SET Setting_Value = JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + cte.[key] + '].sortOrder', 'name'),'$.learnerLandingPage.default.widgets[' + cte.[key] + '].showProgramScore', CAST(0 as BIT)),'$.learnerLandingPage.default.widgets[' + cte.[key] + '].preventSkillCardToggling', CAST(0 as BIT))
GO