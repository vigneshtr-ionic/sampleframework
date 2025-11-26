-- Disable Add Skills Button
WITH cte AS (
	SELECT *
	FROM Application_Settings
	CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') s
	WHERE Setting_Id = 34
	AND (JSON_VALUE(s.value, '$.componentId') = 'skillsView' OR JSON_VALUE(s.value, '$.componentId') = 'categorizedSkillsView')
)
UPDATE cte
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + cte.[key] + '].disableAddSkills', CAST(0 as BIT))
GO

-- Disable Program Category Column
WITH cte AS (
	SELECT *
	FROM Application_Settings
	CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') s
	WHERE Setting_Id = 34
	AND (JSON_VALUE(s.value, '$.componentId') = 'skillsView' OR JSON_VALUE(s.value, '$.componentId') = 'categorizedSkillsView')
)
UPDATE cte
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + cte.[key] + '].disableProgramCategoryColumn', CAST(0 as BIT))
GO