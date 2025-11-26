IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.ojtConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NOT NULL
BEGIN
    UPDATE Application_Settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.ojtConfiguration.isBeta',CAST(1 as BIT) )
	WHERE Setting_Id = 42;
END
GO