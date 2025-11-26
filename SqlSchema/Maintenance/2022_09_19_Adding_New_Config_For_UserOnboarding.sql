IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.lxpOnboardingConfiguration') AS NVARCHAR(max)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for lxp onboarding configuration under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.lxpOnboardingConfiguration', 
			JSON_QUERY('{"enabled": false}')
		)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for lxp onboarding configuration already present under Setting_Id = 42';
GO