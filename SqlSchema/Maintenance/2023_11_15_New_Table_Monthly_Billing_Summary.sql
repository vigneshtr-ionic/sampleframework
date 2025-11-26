IF OBJECT_ID ('Monthly_Billing_Summary', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Monthly_Billing_Summary](
	[Billing_ID] [int] IDENTITY(1,1) NOT NULL,
	[Billing_Status] [int] NOT NULL,
	[Billing_Currency] [nvarchar](10) NOT NULL,
	[Billing_Entity] [int] NOT NULL,
	[Generated_Billing_Value] [decimal](18, 2) NOT NULL,
	[Generated_Billing_Value_USD] [decimal](18, 2) NOT NULL,
	[Final_Billing_Value] [decimal](18, 2) NOT NULL,
	[Final_Billing_Value_USD] [decimal](18, 2) NOT NULL,
	[Final_Billed_Users] [int] NOT NULL,
	[Billed_Users] [int] NOT NULL,
	[Other_Billing_Volume] [int] NULL,
	[Other_Billing_Volume_Units] [int] NULL,
	[Billing_Computation_URL] [nvarchar](500) NOT NULL,
	[Billing_Invoice_No] [nvarchar](150) NULL,
	[Billing_Notes] [nvarchar](500) NOT NULL,
	[Computed_ARR] [decimal](18, 2) NOT NULL,
	[Computed_ARR_Notes] [nvarchar](max) NOT NULL,
	[GeneratedOn] [datetime] NULL,
	[GeneratedBy] [varchar](150) NULL,
	[Year] [int] NOT NULL,
	[Month] [int] NOT NULL,
	[Grow_Deal_Id] [int] NOT NULL
)

END

GO
