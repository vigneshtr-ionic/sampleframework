-- Adding new widget config for newSearch
IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
	AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgets') LIKE '%learnerSearch%')
BEGIN
	Declare @allowedFilterFacets nvarchar(max) = JSON_QUERY('[{"fieldName":"PARTNER_NAME","type":1},{"fieldName":"ESTIMATED_DURATION","type":2},{"fieldName":"LANGUAGES","type":2}]');
	UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, 'append $.learnerLandingPage.default.widgets', 
			JSON_QUERY('{ "componentId": "learnerSearch", "title": "Learner Search", "allowedFilterFacets":' + @allowedFilterFacets + '}')
		) 
	where Setting_Id = 34
END
GO

-- Adding new widgetorder config for newSearch
/* IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgetsOrdering') LIKE '%learnerSearch%')
BEGIN
Declare @json nvarchar(max) = (SELECT JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgetsOrdering') From Application_Settings Where Setting_Id = 34);
Declare @jsonnew nvarchar(max) = '["learnerSearch"]';
SELECT @jsonnew = JSON_MODIFY(
   @jsonnew,
   'append $',
   [value]
)
FROM OPENJSON(@json)
	UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgetsOrdering', JSON_QUERY(@jsonnew)) 
	where Setting_Id = 34
END
GO*/