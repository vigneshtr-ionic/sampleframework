
IF EXISTS (SELECT 1 FROM Application_Settings where Setting_Id = 33 AND JSON_VALUE(Setting_Value, '$.webEntitlements.enableIntelligentDeviceLinks') IS NOT NULL)
BEGIN
	PRINT 'Now Removing --- "webEntitlements.enableIntelligentDeviceLinks" property'; 
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.enableIntelligentDeviceLinks', NULL)
	where Setting_Id = 33 
	AND JSON_VALUE(Setting_Value, '$.webEntitlements.enableIntelligentDeviceLinks') IS NOT NULL;
END
ELSE 
	PRINT 'Already Removed --- "webEntitlements.enableIntelligentDeviceLinks" property';
	
GO