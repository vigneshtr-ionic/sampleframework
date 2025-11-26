DECLARE @settingId INT = 42;

IF EXISTS (
    SELECT 1
    FROM Application_settings
    WHERE Setting_Id = @settingId
    AND JSON_VALUE(Setting_Value, '$.universalFeedbackConfiguration') IS NOT NULL
)
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.universalFeedbackConfiguration.applicableContext',
        JSON_QUERY('{"1":true,"2":true,"3":true}')
    )
    WHERE Setting_Id = @settingId;
END
ELSE
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.universalFeedbackConfiguration',
        JSON_QUERY('{"enabled": false, "applicableContext":{"1":true,"2":true,"3":true}}')
    )
    WHERE Setting_Id = @settingId;
END

GO