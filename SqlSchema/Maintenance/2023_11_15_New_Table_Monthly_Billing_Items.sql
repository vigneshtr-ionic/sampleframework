
IF OBJECT_ID ('Monthly_Billing_Items', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Monthly_Billing_Items](
	[Year] [int] NULL,
	[Month] [int] NULL,
	[Bill] [nvarchar](4000) NULL
) 
END

GO
