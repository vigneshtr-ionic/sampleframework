CREATE TABLE [dbo].[Journey_User_Summary](
	[Journey_Id] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Learning_Items_Assigned] [int] NOT NULL DEFAULT 0,
	[Learning_Items_Completed] [int] NOT NULL DEFAULT 0 ,
	[Learning_Items_Count] [int] NOT NULL DEFAULT 0,
	[Is_Complete] [bit]  NOT NULL
) ON [PRIMARY]
GO