IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.journeyFeatureConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for Journey Analytics under Setting_Id = 42';
UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.journeyFeatureConfiguration', 
		JSON_QUERY(N'{ "adaptiveJourneyAnalyticsWebUrl": "https://disprzanalyticsweb.azurewebsites.net/#/journeyAnalytics" }')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for Journey Analytics already present under Setting_Id = 42';
GO