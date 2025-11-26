update Application_Settings
set setting_value = JSON_MODIFY(
	JSON_MODIFY(
		setting_value, 
		'append $.learnerLandingPage.default.widgets', 
		JSON_QUERY(N'{"componentId":"continueLearningView","containerStyle":{},"title":"Continue Learning"}')
	),
	'append $.learnerLandingPage.default.widgetsOrdering',
	'continueLearningView') where Setting_Id = 34