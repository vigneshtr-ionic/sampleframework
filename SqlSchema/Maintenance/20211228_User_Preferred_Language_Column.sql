
IF COL_LENGTH('Users', 'User_Preferred_Language')  IS NULL
BEGIN
	ALTER TABLE Users
		ADD User_Preferred_Language  NVARCHAR(50) NULL 
END
GO

IF COL_LENGTH('Users_DELETED', 'User_Preferred_Language')  IS NULL
BEGIN
	ALTER TABLE Users_DELETED
		ADD User_Preferred_Language  NVARCHAR(50) NULL 
END
GO

IF (SELECT JSON_VALUE(Setting_Value, '$.clientDefaults.capturePreferredLanguage') FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
    PRINT 'Adding capturePreferredLanguage property in clientDefaults under Setting_Id = 42';
    UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.clientDefaults.capturePreferredLanguage', CAST(0 AS BIT))
	where Setting_Id = 42
END
ELSE
    PRINT 'capturePreferredLanguage property is already exists in clientDefaults under Setting_Id = 42';
GO

