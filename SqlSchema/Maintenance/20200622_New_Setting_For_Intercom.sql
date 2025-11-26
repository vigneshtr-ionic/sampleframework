-- New App Setting for chatSupportProviderConfiguration (language) under System Settings JSON - Setting 42
-- By Vasanth
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.chatSupportProviderConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for clientDefaults under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.chatSupportProviderConfiguration', 
		JSON_QUERY('{"enabled": true, "providerType": 1, "providerConfig": {"appId": "qtlvtba3"}, "applicableContexts": [1,3]}')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for chatSupportProviderConfiguration already present under Setting_Id = 42';
GO

-- Remove existing enableIntercom setting which is not needed any more.
UPDATE Application_settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.enableIntercom', NULL)
WHERE Setting_Id =  33 
AND JSON_VALUE(Setting_Value, '$.webEntitlements.enableIntercom') IS NOT NULL

GO