-- Adding new widget config for customModules
IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
	AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgets') LIKE '%customModulesView%')
BEGIN
	Declare @apiParams nvarchar(max) = JSON_QUERY('{"toExcludeEnrolledModules":true,"skillId":9694}');
	Declare @customModuleConfig nvarchar(max) = JSON_QUERY('{"apiToInvoke":"api/module/nlpSearch","apiCallType":"POST","apiParams":' + @apiParams + '}');
	UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, 'append $.learnerLandingPage.default.widgets', 
			JSON_QUERY('{ "componentId": "customModulesView", "title": "Custom Modules", "customModuleConfig":' + @customModuleConfig + '}')
		) 
	where Setting_Id = 34
END
GO

-- Adding new widgetorder config for customModules
/* IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgetsOrdering') LIKE '%customModulesView%')
BEGIN
UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, 'append $.learnerLandingPage.default.widgetsOrdering', 'customModulesView') 
	where Setting_Id = 34
END
GO*/