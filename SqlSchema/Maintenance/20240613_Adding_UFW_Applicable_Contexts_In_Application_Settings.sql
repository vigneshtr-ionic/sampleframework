
DECLARE @settingId INT = 42;

IF EXISTS (
    SELECT 1
    FROM Application_settings
    CROSS APPLY OPENJSON(Setting_Value, '$.universalFeedbackConfiguration')
    WHERE Setting_Id = @settingId
)
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.universalFeedbackConfiguration.applicableContext',
        JSON_QUERY('{"1":true,"2":false,"3":true}')
    )
    WHERE Setting_Id = @settingId;
END
ELSE
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.universalFeedbackConfiguration',
        JSON_QUERY('{"enabled": false, "applicableContext":{"1":true,"2":false,"3":true}}')
    )
    WHERE Setting_Id = @settingId;
END

GO