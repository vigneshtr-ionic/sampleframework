--InstantApp config
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.appEntitlements') AS NVARCHAR(MAX)) FROM Application_settings WHERE Setting_Id = 33) IS NOT NULL
   BEGIN
       UPDATE Application_Settings
       SET Setting_Value = JSON_MODIFY(Setting_Value,'$.appEntitlements.isInstantAppEnabled', CAST(0 AS BIT))
       WHERE Setting_Id = 33
   END
GO