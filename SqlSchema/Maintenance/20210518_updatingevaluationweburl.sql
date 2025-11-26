Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.peopleEvaluationConfiguration.evaluationsWebUrl',N'https://evaluations-mfe.disprz.com') where Setting_Id = 42
GO

Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.journeyFeatureConfiguration.adaptiveJourneyAnalyticsWebUrl',N'https://disprzanalytics-mfe.disprz.com/#/journeyAnalytics') where Setting_Id = 42
GO

IF EXISTS(Select top 1 * from Application_Settings where Setting_Id = 48) 
BEGIN
update application_settings set setting_value = JSON_MODIFY(Setting_Value,'$.adminReportItems[0].url',N'https://disprzanalytics-mfe.disprz.com/#productrequest') where setting_id = 48
END

GO