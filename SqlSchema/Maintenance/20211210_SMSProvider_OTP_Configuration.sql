IF NOT EXISTS (
select [isNumeric],otpLength,otpExpirySecs,emailOtp from Application_Settings 
		CROSS APPLY 
		(
			select [isNumeric],otpLength,otpExpirySecs,emailOtp
			from OPENJSON(Setting_Value,'$.smsProviderConfiguration.otpConfig')
			WITH 
			(
				[isNumeric] bit '$.isNumeric',
				otpLength int '$.otpLength',
				otpExpirySecs int '$.otpExpirySecs',
				emailOtp bit '$.emailOtp'
			)
		)temp
		where Setting_Id = 42
)
BEGIN

DECLARE @otpCofig NVARCHAR(max) = N'{"isNumeric":true,"otpLength":6,"otpExpirySecs":120,"emailOtp":false}';

Update Application_Settings
set 
Setting_Value = JSON_MODIFY(Setting_Value,'$.smsProviderConfiguration.otpConfig',JSON_QUERY(@otpCofig))
where Setting_Id = 42
END
Go