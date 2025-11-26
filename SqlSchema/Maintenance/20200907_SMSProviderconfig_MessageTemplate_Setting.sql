-- Adding Welcome SMS with password reset link messageTemplates setting for SMSProviderConfig under System Settings JSON - Setting 42
IF NOT EXISTS
(
		select [type],templateId from Application_Settings 
		CROSS APPLY 
		(
			select [type],templateId
			from OPENJSON(Setting_Value,'$.smsProviderConfiguration.providerConfig.messageTemplates')
			WITH 
			(
			[type] varchar(2000) '$.type',
			templateId varchar(2000) '$.templateId'
			)
		)temp
		where Setting_Id = 42 and [type] = 'WELCOME_WITH_RESET_PASSWORD' and templateId = '5f560baa8260714ab45ea917'
	)
BEGIN
	update Application_Settings
	set 
	Setting_Value = JSON_MODIFY(Setting_Value,'append $.smsProviderConfiguration.providerConfig.messageTemplates',
						JSON_QUERY('{"type":"WELCOME_WITH_RESET_PASSWORD","templateId":"5f560baa8260714ab45ea917"}'))
	where Setting_Id = 42
END

Go