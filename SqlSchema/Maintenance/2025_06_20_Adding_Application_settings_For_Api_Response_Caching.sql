IF EXISTS (
    SELECT 
        1 
    FROM Application_Settings 
    WHERE Setting_Id = 42 AND 
        ISJSON(Setting_Value) = 1 AND 
        JSON_QUERY(Setting_Value, '$.apiResponseCachingConfiguration') IS NULL
)
BEGIN
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.apiResponseCachingConfiguration', JSON_QUERY(N'{
        "isEnabled": false
    }'))
    WHERE Setting_Id = 42
END
GO