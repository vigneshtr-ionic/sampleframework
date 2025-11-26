IF (
select otpLimitPerday from Application_Settings 
		CROSS APPLY 
		(
			select otpLimitPerday
			from OPENJSON(Setting_Value,'$.smsProviderConfiguration.otpConfig')
			WITH 
			(
				otpLimitPerday int '$.otpLimitPerday'
			)
		)temp
		where Setting_Id = 42
) is null
BEGIN

UPDATE Application_Settings set Setting_Value =  JSON_MODIFY(Setting_Value,'$.smsProviderConfiguration.otpConfig.otpLimitPerday',0) 
where Setting_Id = 42
END
Go

