-- Adding new widget config for pendingEvaluations
IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
	AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgets') LIKE '%pendingEvaluations%')
BEGIN
	UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, 'append $.learnerLandingPage.default.widgets', 
			JSON_QUERY('{ "componentId": "pendingEvaluations", "title": "Your Feedback is Important" }')
		) 
	where Setting_Id = 34
END
GO

-- New App Setting for People Evaluation under System Settings JSON - Setting 42
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.peopleEvaluationConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for People Evaluation under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.peopleEvaluationConfiguration', 
		JSON_QUERY(N'{ "surveysEnabled" : false, "skillBasedAssessmentsEnabled": false, "evaluationsWebUrl": "https://disprzevaluationsweb.azurewebsites.net/" }')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for People Evaluation already present under Setting_Id = 42';
GO


