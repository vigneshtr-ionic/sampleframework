UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.enableProductFruit', CAST('false' AS bit))
WHERE Setting_Id = 42;