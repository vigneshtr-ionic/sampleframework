IF NOT EXISTS (
    SELECT 1
    FROM application_settings 
    CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.postgreSQLConfiguration'))
    WHERE setting_id = 42 AND [key] = 'enableLeaderboard')
BEGIN
    UPDATE application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value,'$.postgreSQLConfiguration',JSON_QUERY(N'{"enableLeaderboard":false}'))
    WHERE setting_id = 42
END 
GO