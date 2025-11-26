SELECT CAST(ISNULL(JSON_VALUE(Setting_Value, '$.webEntitlements.isCreatorEconomyEnabled'), 'false') AS BIT) AS isCreatorEconomyEnabled
FROM Application_Settings
WHERE Setting_Id = @settingId
AND JSON_QUERY(Setting_Value, '$.webEntitlements') IS NOT NULL
AND JSON_QUERY(Setting_Value, '$.webEntitlements') <> ''