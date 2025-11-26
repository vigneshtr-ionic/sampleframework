IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.twoFactorAuth') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 41) IS NULL
Begin
PRINT 'Adding new setting for 2FA under Setting_Id = 41';
UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.twoFactorAuth', 
		JSON_QUERY(N'{ "isEnabled": false, "onlyFirstTime": false, "forgotPassword":false,"smsProvider" : 0}')
	)
	WHERE Setting_Id = 41;

END
ELSE 
	PRINT 'Setting for 2FA already present under Setting_Id = 41';
GO
GO

