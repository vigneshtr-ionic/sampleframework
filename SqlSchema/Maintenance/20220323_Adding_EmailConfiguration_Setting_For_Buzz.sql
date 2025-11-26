IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.buzzConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for buzzConfiguration under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.buzzConfiguration', 
		JSON_QUERY('{"emailConfiguration":{"administrator": true, "trainer": true, "learner": true}}')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for buzzConfiguration already present under Setting_Id = 42';
GO