UPDATE Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.twoFactorAuth',null) where setting_id = 41
GO

IF EXISTS(Select 1 from Application_Settings Where Setting_Id = 41 and JSON_VALUE(Setting_Value,'$.mfaConguration') IS NULL)
BEGIN
PRINT 'Updating new Mfa configuration...';
Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.mfaConfiguration', JSON_QUERY('{"loginFlow":{"enabled":false,"onlyForFirstTime":false,"initialPasswordSetup":0,"availableAdditionalAuthSteps":[]},"forgotPasswordFlow":{"enabled":false,"availableAdditionalAuthSteps":[]}}')) Where Setting_Id = 41
END
GO