IF COL_LENGTH('Constants_SMS_Notifications', 'SMS_Template_Id') IS NULL
BEGIN
	ALTER TABLE Constants_SMS_Notifications
	ADD SMS_Template_Id NVARCHAR(500) NULL
END
GO

IF COL_LENGTH('Constants_SMS_Notifications', 'Client_SMS_Template_Id') IS NULL
BEGIN
	ALTER TABLE Constants_SMS_Notifications
	ADD Client_SMS_Template_Id NVARCHAR(500) NULL
END
GO