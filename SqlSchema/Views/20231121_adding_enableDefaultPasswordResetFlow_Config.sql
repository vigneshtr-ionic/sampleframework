Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.mfaConfiguration.enableDefaultPasswordResetFlow',CAST(0 AS BIT)) where Setting_Id = 41
GO