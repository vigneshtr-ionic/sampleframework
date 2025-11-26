update Application_Settings SET setting_value = JSON_MODIFY(setting_value, '$.journeyFeatureConfiguration.adaptiveJourneyAnalyticsWebUrl',  NULL) WHERE Setting_Id = 42
GO
update Application_Settings SET setting_value = JSON_MODIFY(setting_value, '$.journeyFeatureConfiguration.journeySequenceWebUrl',  NULL) WHERE Setting_Id = 42
GO