

BEGIN
   IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                   WHERE User_Role_Permission_Id=141)
   BEGIN
		SET IDENTITY_INSERT Constants_Role_Permissions ON

		INSERT INTO Constants_Role_Permissions 
		(User_Role_Permission_Id,
		User_Role_Permission_Name,
		User_Role_Permission_Segment,
		User_Role_Permission_Level,
		User_Role_Permission_Context_Id
		)
		VALUES 
		(141,
		 'View Billing',
		 'Corporate',
		 'Product',
		 3
		)

		SET IDENTITY_INSERT Constants_Role_Permissions OFF
   END
   ELSE
   BEGIN
		PRINT '141 PERMISSION ID ALREADY EXISTS'
   END
END
GO




---- End of Script 1



IF OBJECT_ID ('Monthly_Billing_Items', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Monthly_Billing_Items](
	[Year] [int] NULL,
	[Month] [int] NULL,
	[Bill] [nvarchar](4000) NULL
) 
END

GO
---- End of Script 2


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
---- End of Script 3


IF OBJECT_ID ('Monthly_Billing_Users', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Monthly_Billing_Users](
	[Id] [int] IDENTITY(1,1) NOT NULL,
	[Year] [int] NOT NULL,
	[Month] [int] NOT NULL,
	[Type] [nvarchar](250) NULL,
	[Created_On] [datetime] NOT NULL,
	[Deleted_On] [datetime] NULL,
	[Deactivated_On] [datetime] NULL,
	[Is_Excluded] [bit] NOT NULL,
	[User_Id] [int] NOT NULL
)

END

GO
---- End of Script 4


IF NOT EXISTS (SELECT 1 FROM Application_Settings CROSS APPLY OPENJSON(Setting_Value, '$.adminReportItems') WHERE Setting_id = 48 and JSON_VALUE(value, '$.reportId') = 'billingreport')
BEGIN
	UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, 'append $.adminReportItems',
    JSON_QUERY(N'{"name":"Billing Report","iconCls":"","enabled":true,"reportViewType":"reports","sectionName":"","url":"https://disprzanalytics-mfe.disprz.com/#billingReport","reportId":"billingreport"}'))
    WHERE Setting_Id = 48;
END
GO
---- End of Script 5
