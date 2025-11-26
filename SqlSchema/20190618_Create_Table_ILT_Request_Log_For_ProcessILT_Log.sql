CREATE TABLE [dbo].[ILT_Request_Log](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Log_Id] [int] IDENTITY(1,1) NOT NULL,
	[User_Id] [int] NOT NULL,
	[Batch_Id] [int] NOT NULL,
	[Level] [int] NULL,
	[Manager_Id] [int] NULL,
	[Event_Type] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL
) ON [PRIMARY]

GO




