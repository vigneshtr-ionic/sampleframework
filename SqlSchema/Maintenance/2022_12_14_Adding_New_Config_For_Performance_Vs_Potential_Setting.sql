IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.performanceVsPotentialConfiguration') AS NVARCHAR(max)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for Performance Vs Potential configuration under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.performanceVsPotentialConfiguration', 
			JSON_QUERY('{"filterUdfFields":[],"KPIMetricId": 0}')
		)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for Performance Vs Potential configuration already present under Setting_Id = 42';
GO