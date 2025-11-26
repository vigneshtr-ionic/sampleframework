/****** Object:  Table [dbo].[User_Device_Notification_Register]    Script Date: 13-07-2017 14:49:49 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[User_Device_Notification_Register](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Device_Id] [nvarchar](250) NOT NULL,
	[Device_Notification_Identifier] [nvarchar](250) NOT NULL,
	[Device_Type] [nvarchar](250) NULL,
	[User_Agent_String] [nvarchar](500) NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_User_Device_Notification_Register_1] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO
/****** Object:  Table [dbo].[User_Device_Notification_Register_DELETED]    Script Date: 13-07-2017 14:49:50 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[User_Device_Notification_Register_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Device_Id] [nvarchar](250) NOT NULL,
	[Device_Notification_Identifier] [nvarchar](250) NOT NULL,
	[Device_Type] [nvarchar](250) NULL,
	[User_Agent_String] [nvarchar](500) NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_User_Device_Notification_Register_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[User_Device_Notification_Register] ADD  CONSTRAINT [DF_Table_1_Updated_On]  DEFAULT (getutcdate()) FOR [Device_Notification_Identifier]
GO
ALTER TABLE [dbo].[User_Device_Notification_Register] ADD  CONSTRAINT [DF_User_Device_Notification_Register_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[User_Device_Notification_Register_DELETED] ADD  CONSTRAINT [DF_User_Device_Notification_Register_DELETED_Device_Notification_Identifier]  DEFAULT (getutcdate()) FOR [Device_Notification_Identifier]
GO
ALTER TABLE [dbo].[User_Device_Notification_Register_DELETED] ADD  CONSTRAINT [DF_User_Device_Notification_Register_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[User_Device_Notification_Register]  WITH CHECK ADD  CONSTRAINT [FK_User_Device_Notification_Register_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO
ALTER TABLE [dbo].[User_Device_Notification_Register] CHECK CONSTRAINT [FK_User_Device_Notification_Register_Users]
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Manufacturer & Model' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Device_Notification_Register', @level2type=N'COLUMN',@level2name=N'Device_Type'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Manufacturer & Model' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Device_Notification_Register_DELETED', @level2type=N'COLUMN',@level2name=N'Device_Type'
GO
