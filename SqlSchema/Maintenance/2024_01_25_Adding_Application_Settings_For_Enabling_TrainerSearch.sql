IF EXISTS (
    SELECT 1 FROM Application_Settings WHERE Setting_Id = 39 
    AND ISJSON(Setting_Value) = 1
    AND JSON_VALUE(Setting_Value, '$.searchConfiguration.provider') = 'cerebro'
    AND JSON_VALUE(Setting_Value, '$.searchConfiguration.enableTrainerSearch') IS NULL
)
BEGIN 
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.searchConfiguration.enableTrainerSearch', CAST(1 AS BIT))
    WHERE Setting_Id = 39
END
GO
