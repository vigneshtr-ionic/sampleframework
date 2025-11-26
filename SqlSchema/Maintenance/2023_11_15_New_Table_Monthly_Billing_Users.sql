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
