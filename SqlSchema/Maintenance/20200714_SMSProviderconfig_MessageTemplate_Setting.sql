-- Adding messageTemplates setting for SMSProviderConfig under System Settings JSON - Setting 42
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.smsProviderConfiguration.providerConfig.messageTemplates') AS NVARCHAR(1000)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding messageTemplates settings for smsProviderConfiguration under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.smsProviderConfiguration.providerConfig.messageTemplates', 
			JSON_QUERY('[{"type": "USER_WELCOME","templateId": "5efadbb4d6fc055b1d5d80a4"},{"type": "MODULE_ASSIGNMENT","templateId": "5efae0bed6fc057e605a8e1b"},{"type": "MODULE_REMINDER","templateId": "5efadf1ad6fc0502551f3422"}]')
		)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'MessageTemplates setting for smsProviderConfiguration is already present under Setting_Id = 42';
GO