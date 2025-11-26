IF NOT EXISTS (
    SELECT 1
FROM application_settings 
    CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.webEntitlements'))
WHERE setting_id = 33 AND [key] = 'ContentCollectionConfiguration')
BEGIN
    UPDATE application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.ContentCollectionConfiguration', JSON_QUERY(N'{"isEnabled": false, "minContentCount": 3, "maxContentCount":12}'))
    WHERE setting_id = 33
END 
GO