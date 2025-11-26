BEGIN TRANSACTION
SET QUOTED_IDENTIFIER ON
SET ARITHABORT ON
SET NUMERIC_ROUNDABORT OFF
SET CONCAT_NULL_YIELDS_NULL ON
SET ANSI_NULLS ON
SET ANSI_PADDING ON
SET ANSI_WARNINGS ON
COMMIT
BEGIN TRANSACTION
GO
ALTER TABLE dbo.Module_Audiences ADD
	Is_Replay_Accessible bit NULL
GO
ALTER TABLE dbo.Module_Audiences ADD CONSTRAINT
	DF_Module_Audiences_Is_Replay_Accessible DEFAULT 1 FOR Is_Replay_Accessible
GO
ALTER TABLE dbo.Module_Audiences SET (LOCK_ESCALATION = TABLE)
GO
COMMIT

Update Module_Audiences SET Is_Replay_accessible = 1
GO


BEGIN TRANSACTION
SET QUOTED_IDENTIFIER ON
SET ARITHABORT ON
SET NUMERIC_ROUNDABORT OFF
SET CONCAT_NULL_YIELDS_NULL ON
SET ANSI_NULLS ON
SET ANSI_PADDING ON
SET ANSI_WARNINGS ON
COMMIT
BEGIN TRANSACTION
GO
ALTER TABLE dbo.Module_Audiences_DELETED ADD
	Is_Replay_Accessible bit NULL
GO
ALTER TABLE dbo.Module_Audiences_DELETED ADD CONSTRAINT
	DF_Module_Audiences_DELETED_Is_Replay_accessible DEFAULT 1 FOR Is_Replay_accessible
GO
ALTER TABLE dbo.Module_Audiences_DELETED SET (LOCK_ESCALATION = TABLE)
GO
COMMIT

Update Module_Audiences_DELETED SET Is_Replay_accessible = 1
GO
/****** Object:  Table [dbo].[Live_Module_Configuration]    Script Date: 21-07-2016 15:04:49 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Live_Module_Configuration](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Live_Module_Id] [int] NOT NULL,
	[Replay_Accessibility_Status] [int] NOT NULL,
	[Replay_Availability_Status] [int] NOT NULL,
	[Available_From] [datetime] NULL,
	[Available_Until] [datetime] NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Live_Module_Configuration] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Live_Module_Configuration_DELETED]    Script Date: 21-07-2016 15:04:49 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Live_Module_Configuration_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Live_Module_Id] [int] NOT NULL,
	[Replay_Accessibility_Status] [int] NOT NULL,
	[Replay_Availability_Status] [int] NOT NULL,
	[Available_From] [datetime] NULL,
	[Available_Until] [datetime] NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Live_Module_Configuration_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
ALTER TABLE [dbo].[Live_Module_Configuration] ADD  CONSTRAINT [DF_Live_Module_Configuration_Replay_Accessibility_Status]  DEFAULT ((1)) FOR [Replay_Accessibility_Status]
GO
ALTER TABLE [dbo].[Live_Module_Configuration] ADD  CONSTRAINT [DF_Live_Module_Configuration_Replay_Availability_Status]  DEFAULT ((1)) FOR [Replay_Availability_Status]
GO
ALTER TABLE [dbo].[Live_Module_Configuration] ADD  CONSTRAINT [DF_Live_Module_Configuration_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Live_Module_Configuration]  WITH CHECK ADD  CONSTRAINT [FK_Live_Module_Configuration_Modules] FOREIGN KEY([Live_Module_Id])
REFERENCES [dbo].[Modules] ([Module_ID])
GO
ALTER TABLE [dbo].[Live_Module_Configuration] CHECK CONSTRAINT [FK_Live_Module_Configuration_Modules]
GO

