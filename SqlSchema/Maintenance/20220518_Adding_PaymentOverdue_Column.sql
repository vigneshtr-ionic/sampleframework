IF COL_LENGTH('Organization_Information', 'Payment_Overdue') IS NULL
BEGIN	
	ALTER TABLE Organization_Information
	ADD Payment_Overdue NVARCHAR(500);
END

GO

IF COL_LENGTH('Organization_Information_DELETED', 'Payment_Overdue') IS NULL
BEGIN	
	ALTER TABLE Organization_Information_DELETED
	ADD Payment_Overdue NVARCHAR(500);
END

GO

IF COL_LENGTH('Organization_Information', 'Payment_Overdue') IS NOT NULL
BEGIN	
	UPDATE Organization_Information
	SET Payment_Overdue = '{"enabled": false,"paymentOverdueDate": ""}'
END

GO