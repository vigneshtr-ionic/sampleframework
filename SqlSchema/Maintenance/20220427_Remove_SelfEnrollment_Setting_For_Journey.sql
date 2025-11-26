update Application_Settings SET setting_value = JSON_MODIFY(setting_value, '$.appEntitlements.isSelfEnrollmentEnabledForJourney',  NULL) WHERE Setting_Id = 33
GO