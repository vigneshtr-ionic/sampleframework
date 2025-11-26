IF NOT EXISTS 
(
    SELECT 1
    FROM Application_Settings 
    CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.webEntitlements'))
    WHERE Setting_Id = 33 AND [key] = 'isCreatorEconomyEnabled'
)
BEGIN
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.isCreatorEconomyEnabled', CAST(0 AS BIT))
    WHERE Setting_Id = 33
END 

GO