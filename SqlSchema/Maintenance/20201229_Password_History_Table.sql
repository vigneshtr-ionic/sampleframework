/****** Object:  Table [dbo].[User_Password_History]    Script Date: 12/28/2020 12:06:28 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[User_Password_History]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[User_Password_History](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_User_Password_History] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
END
GO
/****** Object:  Table [dbo].[User_Password_History_Deleted]    Script Date: 12/28/2020 12:06:28 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[User_Password_History_Deleted]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[User_Password_History_Deleted](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_User_Password_History_Deleted] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
END
GO
IF NOT EXISTS (SELECT * FROM sys.foreign_keys WHERE object_id = OBJECT_ID(N'[dbo].[FK_User_Password_History_Users]') AND parent_object_id = OBJECT_ID(N'[dbo].[User_Password_History]'))
ALTER TABLE [dbo].[User_Password_History]  WITH CHECK ADD  CONSTRAINT [FK_User_Password_History_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO
IF  EXISTS (SELECT * FROM sys.foreign_keys WHERE object_id = OBJECT_ID(N'[dbo].[FK_User_Password_History_Users]') AND parent_object_id = OBJECT_ID(N'[dbo].[User_Password_History]'))
ALTER TABLE [dbo].[User_Password_History] CHECK CONSTRAINT [FK_User_Password_History_Users]
GO
