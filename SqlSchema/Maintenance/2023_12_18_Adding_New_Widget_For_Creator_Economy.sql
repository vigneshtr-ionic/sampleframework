IF NOT EXISTS(
    SELECT 1 
    FROM Application_Settings 
    WHERE Setting_Id = 34 
    AND Setting_Value IS NOT NULL 
    AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgets') IS NOT NULL 
    AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgets') LIKE '%creatorEconomy%'
)
BEGIN
    UPDATE Application_Settings 
    SET Setting_Value = JSON_MODIFY(
        ISNULL(Setting_Value, '{}'), 
        'append $.learnerLandingPage.default.widgets', 
        JSON_QUERY('{"componentId": "creatorEconomy", "title": "Creator Economy"}')
    )
    WHERE Setting_Id = 34;
END
GO

IF NOT EXISTS(
    SELECT 1 
    FROM Application_Settings 
    WHERE Setting_Id = 34 
    AND Setting_Value IS NOT NULL 
    AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgetsOrdering') IS NOT NULL 
    AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgetsOrdering') LIKE '%creatorEconomy%'
)
BEGIN
    UPDATE Application_Settings 
    SET Setting_Value = JSON_MODIFY(
        ISNULL(Setting_Value, '{}'), 
        'append $.learnerLandingPage.default.widgetsOrdering', 
        'creatorEconomy'
    )
    WHERE Setting_Id = 34;
END
GO
