IF NOT EXISTS(
SELECT column_name FROM INFORMATION_SCHEMA.columns 
WHERE TABLE_NAME='Monthly_Billing_Users' AND column_name = 'Instance_Db_Pointer')
BEGIN
	ALTER TABLE Monthly_Billing_Users
	ADD Instance_Db_Pointer NVARCHAR(200) 
END
GO