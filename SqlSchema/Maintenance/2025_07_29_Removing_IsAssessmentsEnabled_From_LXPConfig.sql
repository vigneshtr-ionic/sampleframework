
IF EXISTS (SELECT 1 FROM Application_Settings where Setting_Id = 42 AND JSON_VALUE(Setting_Value, '$.lxpConfigurations.defaults.isAssessmentsEnabled') IS NOT NULL)
BEGIN
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.lxpConfigurations.defaults.isAssessmentsEnabled', NULL)
	where Setting_Id = 42
	AND JSON_VALUE(Setting_Value, '$.lxpConfigurations.defaults.isAssessmentsEnabled') IS NOT NULL;
END
ELSE 
	PRINT 'Already Removed --- "lxpConfigurations.defaults.isAssessmentsEnabled" property';
	
GO

