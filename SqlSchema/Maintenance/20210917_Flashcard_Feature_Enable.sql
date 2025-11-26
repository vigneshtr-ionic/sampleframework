IF (SELECT JSON_VALUE(Setting_Value,'$.featureEnabled') FROM Application_Settings WHERE Setting_Id = 43) IS NULL
BEGIN
	PRINT 'Adding featureEnabled property under Setting_Id = 43';
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.featureEnabled', CAST(1 AS BIT))
	WHERE Setting_Id = 43
END
ELSE
	PRINT 'featureEnabled property is already exists under Setting_Id = 43';
GO