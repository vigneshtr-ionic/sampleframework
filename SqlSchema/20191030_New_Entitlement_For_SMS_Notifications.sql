update Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.isSMSNotificationsEnabled', CAST(0 AS BIT))
where setting_Id = 33
GO