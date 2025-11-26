UPDATE Application_settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport', cast('true' as bit))
WHERE Setting_Id = 42;
GO