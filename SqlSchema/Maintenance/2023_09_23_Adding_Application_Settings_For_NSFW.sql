IF EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 39 AND JSON_VALUE(Setting_Value, '$.enableNSFWContentManagement') IS NULL)
BEGIN 
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.enableNSFWContentManagement', CAST(0 AS BIT))
    WHERE Setting_Id = 39
END
GO
