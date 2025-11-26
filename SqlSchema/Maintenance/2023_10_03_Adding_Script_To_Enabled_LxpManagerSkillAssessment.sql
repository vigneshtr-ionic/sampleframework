IF EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 47 AND JSON_VALUE(Setting_Value, '$.managerAssesmentConfiguration') IS NULL)
BEGIN 
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.managerAssesmentConfiguration', JSON_QUERY(N'{
        "isEnabled": false,
        "preferredManagerType": 1
    }'))
    WHERE Setting_Id = 47
END
GO