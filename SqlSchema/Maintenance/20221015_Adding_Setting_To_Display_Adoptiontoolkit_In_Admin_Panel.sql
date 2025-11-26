IF NOT EXISTS (
    SELECT 1
FROM application_settings 
    CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.webEntitlements'))
WHERE setting_id = 33 AND [key] = 'includeAdoptionToolkitInAdminPanel')
BEGIN
    UPDATE application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.includeAdoptionToolkitInAdminPanel', CAST(0 AS BIT))
    WHERE setting_id = 33
END 
GO