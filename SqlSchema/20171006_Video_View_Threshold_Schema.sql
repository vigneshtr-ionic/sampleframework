
INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (19
           ,'Restriction Configuration for Video Activity views'
           ,'' -- '{"durationThresholdPercentage": 80}, {"allowedViewCount": 3}'
           ,GETUTCDATE())
GO

/*
   07 October 201714:54:49
   User: sa
   Server: eng.learntron.net
   Database: Skilltron_DevK12
   Application: 
*/

/* To prevent any potential data loss issues, you should review this script in detail before running it outside the context of the database designer.*/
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
ALTER TABLE dbo.Learner_Activity_Analytics ADD
	Is_Accessed_Online bit NOT NULL CONSTRAINT DF_Learner_Activity_Analytics_Access_Mode DEFAULT 1
GO
DECLARE @v sql_variant 
SET @v = N''
EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'Learner_Activity_Analytics', N'COLUMN', N'Is_Accessed_Online'
GO
ALTER TABLE dbo.Learner_Activity_Analytics SET (LOCK_ESCALATION = TABLE)
GO
COMMIT



/*
   07 October 201714:56:20
   User: sa
   Server: eng.learntron.net
   Database: Skilltron_DevK12
   Application: 
*/

/* To prevent any potential data loss issues, you should review this script in detail before running it outside the context of the database designer.*/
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
ALTER TABLE dbo.Learner_Activity_Analytics_DELETED ADD
	Is_Accessed_Online bit NOT NULL CONSTRAINT DF_Learner_Activity_Analytics_DELETED_Is_Accessed_Online DEFAULT ((1))
GO
DECLARE @v sql_variant 
SET @v = N''
EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'Learner_Activity_Analytics_DELETED', N'COLUMN', N'Is_Accessed_Online'
GO
ALTER TABLE dbo.Learner_Activity_Analytics_DELETED SET (LOCK_ESCALATION = TABLE)
GO
COMMIT




/****** Object:  Table [dbo].[Activity_View_Log]    Script Date: 07-10-2017 16:59:26 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Activity_View_Log](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Activity_Id] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Allowed_View_Count] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Activity_View_Log] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO
/****** Object:  Table [dbo].[Activity_View_Log_DELETED]    Script Date: 07-10-2017 16:59:26 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Activity_View_Log_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Activity_Id] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Allowed_View_Count] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Activity_View_Log_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Activity_View_Log] ADD  CONSTRAINT [DF_Activity_View_Log_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Activity_View_Log_DELETED] ADD  CONSTRAINT [DF_Activity_View_Log_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Activity_View_Log]  WITH CHECK ADD  CONSTRAINT [FK_Activity_View_Log_Activities] FOREIGN KEY([Activity_Id])
REFERENCES [dbo].[Activities] ([Activity_ID])
GO
ALTER TABLE [dbo].[Activity_View_Log] CHECK CONSTRAINT [FK_Activity_View_Log_Activities]
GO
ALTER TABLE [dbo].[Activity_View_Log]  WITH CHECK ADD  CONSTRAINT [FK_Activity_View_Log_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO
ALTER TABLE [dbo].[Activity_View_Log] CHECK CONSTRAINT [FK_Activity_View_Log_Users]
GO


