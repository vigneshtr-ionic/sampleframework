IF COL_LENGTH('Journey_Mandatory_Learning', 'Order_No') IS  NULL
BEGIN
	ALTER TABLE Journey_Mandatory_Learning ADD Order_No int;
END	
GO

IF COL_LENGTH('Journey_Mandatory_Learning', 'Launch_Day') IS  NULL
BEGIN
	ALTER TABLE Journey_Mandatory_Learning ADD Launch_Day int;
END	
GO