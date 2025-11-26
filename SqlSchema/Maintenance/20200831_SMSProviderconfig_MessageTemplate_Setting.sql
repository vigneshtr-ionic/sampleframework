-- Adding new messageTemplates setting for SMSProviderConfig under System Settings JSON - Setting 42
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
		where Setting_Id = 42 and [type] = 'FORGOT_USERNAME' and templateId = '5f4bacbed6fc057e243f5353'
	)
	BEGIN
		update Application_Settings
		set 
		Setting_Value = JSON_MODIFY(Setting_Value,'append $.smsProviderConfiguration.providerConfig.messageTemplates',
							JSON_QUERY('{"type":"FORGOT_USERNAME","templateId":"5f4bacbed6fc057e243f5353"}'))
		where Setting_Id = 42
	END

	Go

IF NOT EXISTS
(
		select [type],templateId from Application_Settings 
		CROSS APPLY 
		(
			select [type],templateId from
			OPENJSON(Setting_Value,'$.smsProviderConfiguration.providerConfig.messageTemplates')
			WITH 
			(
			[type] varchar(2000) '$.type',
			templateId varchar(2000) '$.templateId'
			)
		)temp
		where Setting_Id = 42 and [type] = 'FORGOT_PASSWORD' and templateId = '5f4d0addd6fc053dc36c9f73'
	)
	BEGIN
		update Application_Settings
		set 
		Setting_Value = JSON_MODIFY(Setting_Value,'append $.smsProviderConfiguration.providerConfig.messageTemplates',
							JSON_QUERY('{"type":"FORGOT_PASSWORD","templateId":"5f4d0addd6fc053dc36c9f73"}'))
		where Setting_Id = 42
	END



