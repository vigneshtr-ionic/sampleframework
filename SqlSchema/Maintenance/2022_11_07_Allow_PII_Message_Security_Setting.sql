-- Setting to display PII message on Add users and user defined fields screen
-- default value will be false
-- need to turn true on request basis

IF (Select JSON_VALUE(Setting_Value, '$.enablePrivacyControl')  FROM Application_Settings where Setting_Id = 41) IS NULL
BEGIN
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.enablePrivacyControl', CAST('false' AS BIT))
	WHERE Setting_Id = 41
END