IF (SELECT JSON_VALUE(Setting_Value,'$.clientDefaults.toEnableProctoring') FROM Application_Settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding toEnableProctoring property to clientDefaultsunder Setting_Id = 42';
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.clientDefaults.toEnableProctoring', CAST(0 AS BIT))
	WHERE Setting_Id = 42
END
ELSE
	PRINT 'toEnableProctoring property is already in clientDefaults exists under Setting_Id = 42';
GO