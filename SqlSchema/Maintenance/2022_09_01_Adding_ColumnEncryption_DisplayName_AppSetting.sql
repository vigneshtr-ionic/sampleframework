--Added for column encryption

IF COL_LENGTH('USERS', 'Display_Name') IS NULL
BEGIN
	ALTER TABLE USERS ADD  Display_Name NVARCHAR(300)
END
GO

IF COL_LENGTH('USERS_DELETED', 'Display_Name') IS NULL
BEGIN
	ALTER TABLE USERS_DELETED ADD Display_Name NVARCHAR(300)
END
GO

IF (Select JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') from Application_Settings where Setting_Id = 41) IS NULL
BEGIN
	UPDATE Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.piiDataEncyrpted',CAST(0 AS BIT)) where Setting_Id = 41
END 

GO


