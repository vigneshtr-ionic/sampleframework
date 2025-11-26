UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(
    Setting_Value,
    '$.artifactModuleConfig.isNewTimeSpentFrameworkEnabled',
    CAST(0 as BIT)
)
WHERE Setting_Id = 44;