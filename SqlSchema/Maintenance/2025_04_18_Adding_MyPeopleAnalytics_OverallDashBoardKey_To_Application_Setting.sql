UPDATE Application_Settings
SET Setting_Value =  JSON_MODIFY(Setting_Value, '$.myPeopleAnalytics', JSON_QUERY('{"isOverallDashboardEnabled": false}')),
    Updated_On = GETUTCDATE()
WHERE Setting_Id = 42;

GO;