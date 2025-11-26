
IF EXISTS (SELECT 1 FROM Application_Settings where Setting_Id = 33 AND JSON_VALUE(Setting_Value, '$.webEntitlements.isOrgAnalyticsEnabled') IS NOT NULL)
BEGIN
	PRINT 'Now Removing --- "webEntitlements.isOrgAnalyticsEnabled" property'; 
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.isOrgAnalyticsEnabled', NULL)
	where Setting_Id = 33 
	AND JSON_VALUE(Setting_Value, '$.webEntitlements.isOrgAnalyticsEnabled') IS NOT NULL;
END
ELSE 
	PRINT 'Already Removed --- "webEntitlements.isOrgAnalyticsEnabled" property';
	
GO