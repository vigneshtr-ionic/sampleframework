IF EXISTS (
    SELECT JSON_VALUE(Setting_Value, '$.webEntitlements.ContentCollectionConfiguration')
FROM application_settings 
WHERE setting_id = 33
)
BEGIN
    UPDATE application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.ContentCollectionConfiguration.minContentCount', 1)
    WHERE setting_id = 33
END 
GO
