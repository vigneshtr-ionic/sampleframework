update Application_Settings SET setting_value = JSON_MODIFY(setting_value, '$.appEntitlements.isSelfEnrollmentEnabledForJourney',  CAST(0 as BIT)) WHERE Setting_Id = 33
GO