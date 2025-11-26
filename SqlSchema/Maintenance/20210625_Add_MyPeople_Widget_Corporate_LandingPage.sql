--Adding My people widget in Corporate Landing Page

IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
	AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgets') LIKE '%myReportees%')
BEGIN
	UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, 'append $.learnerLandingPage.default.widgets', 
			JSON_QUERY('{ "componentId": "myReportees", "title": "My people" }')
		) 
	where Setting_Id = 34
END
GO