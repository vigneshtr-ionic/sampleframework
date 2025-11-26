DECLARE @settingId INT = 42;

IF EXISTS (
    SELECT 1
    FROM Application_settings
    CROSS APPLY OPENJSON(Setting_Value, '$.chatSupportProviderConfiguration')
    WHERE Setting_Id = @settingId
)
BEGIN
    -- Update the existing chatSupportProviderConfiguration to include exclusive contexts
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.chatSupportProviderConfiguration.exclusiveContexts',
        JSON_QUERY('{"2":"71f72a9d-7235-41b9-8081-a127eea215af"}')
    )
    WHERE Setting_Id = @settingId;
END

GO