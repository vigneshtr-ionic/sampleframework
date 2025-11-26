IF NOT EXISTS (
    SELECT 1
FROM application_settings 
    CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.skillBuilderConfiguration'))
WHERE setting_id = 42)
BEGIN
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.skillBuilderConfiguration', JSON_QUERY(N'{"enabled": false}'))
    WHERE setting_id = 42
END 
GO