WITH cte AS (
	SELECT *
	FROM Application_Settings
	CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') s
	WHERE Setting_Id = 34
	AND JSON_VALUE(s.value, '$.componentId')= 'learningRecommendations'
)
UPDATE cte
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + cte.[key] + '].title', 'Recommendations based on')
GO