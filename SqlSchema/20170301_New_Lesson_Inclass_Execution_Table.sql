/****** Object:  Table [dbo].[Lesson_Inclass_Execution]    Script Date: 01-03-2017 07:38:53 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Lesson_Inclass_Execution](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Plan_Item_Key] [int] NOT NULL,
	[Batch_Id] [int] NOT NULL,
	[Launched_By] [int] NOT NULL,
	[Launch_Date] [datetime] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Lesson_Inclass_Execution] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO
/****** Object:  Table [dbo].[Lesson_Inclass_Execution_DELETED]    Script Date: 01-03-2017 07:38:53 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Lesson_Inclass_Execution_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Plan_Item_Key] [int] NOT NULL,
	[Batch_Id] [int] NOT NULL,
	[Launched_By] [int] NOT NULL,
	[Launch_Date] [datetime] NOT NULL,
	[Updated_On] [datetime] NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Lesson_Inclass_Execution] ADD  CONSTRAINT [DF_Table_1_Is_Launched]  DEFAULT ((0)) FOR [Launched_By]
GO
ALTER TABLE [dbo].[Lesson_Inclass_Execution] ADD  CONSTRAINT [DF_Lesson_Inclass_Execution_Launch_Date]  DEFAULT (getutcdate()) FOR [Launch_Date]
GO
ALTER TABLE [dbo].[Lesson_Inclass_Execution] ADD  CONSTRAINT [DF_Lesson_Inclass_Execution_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Lesson_Inclass_Execution_DELETED] ADD  CONSTRAINT [DF_Lesson_Inclass_Execution_DELETED_Launched_By]  DEFAULT ((0)) FOR [Launched_By]
GO
ALTER TABLE [dbo].[Lesson_Inclass_Execution_DELETED] ADD  CONSTRAINT [DF_Lesson_Inclass_Execution_DELETED_Launch_Date]  DEFAULT (getutcdate()) FOR [Launch_Date]
GO
ALTER TABLE [dbo].[Lesson_Inclass_Execution_DELETED] ADD  CONSTRAINT [DF_Lesson_Inclass_Execution_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Lesson_Inclass_Execution]  WITH CHECK ADD  CONSTRAINT [FK_Lesson_Inclass_Execution_Batches] FOREIGN KEY([Batch_Id])
REFERENCES [dbo].[Batches] ([Batch_ID])
GO
ALTER TABLE [dbo].[Lesson_Inclass_Execution] CHECK CONSTRAINT [FK_Lesson_Inclass_Execution_Batches]
GO
ALTER TABLE [dbo].[Lesson_Inclass_Execution]  WITH CHECK ADD  CONSTRAINT [FK_Lesson_Inclass_Execution_Users] FOREIGN KEY([Launched_By])
REFERENCES [dbo].[Users] ([User_Id])
GO
ALTER TABLE [dbo].[Lesson_Inclass_Execution] CHECK CONSTRAINT [FK_Lesson_Inclass_Execution_Users]
GO


--------

/*
   01 March 201719:07:07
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
ALTER TABLE dbo.Lesson_Execution_DELETED
	DROP CONSTRAINT DF_Lesson_Execution_DELETED_Live_Session_Id
GO
CREATE TABLE dbo.Tmp_Lesson_Execution_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	Plan_Item_Key int NOT NULL,
	Batch_Id int NOT NULL,
	Is_Launched bit NOT NULL,
	Launch_Date datetime NOT NULL,
	Due_By datetime NULL,
	Completion_Count int NOT NULL,
	Execution_Meta_Data nvarchar(MAX) NOT NULL,
	Updated_On datetime NOT NULL,
	Live_Session_Id int NOT NULL
	)  ON [PRIMARY]
	 TEXTIMAGE_ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_Lesson_Execution_DELETED SET (LOCK_ESCALATION = TABLE)
GO
ALTER TABLE dbo.Tmp_Lesson_Execution_DELETED ADD CONSTRAINT
	DF_Lesson_Execution_DELETED_Live_Session_Id DEFAULT ((0)) FOR Live_Session_Id
GO
IF EXISTS(SELECT * FROM dbo.Lesson_Execution_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_Lesson_Execution_DELETED (Plan_Item_Key, Batch_Id, Is_Launched, Launch_Date, Due_By, Completion_Count, Execution_Meta_Data, Updated_On, Live_Session_Id)
		SELECT Plan_Item_Key, Batch_Id, Is_Launched, Launch_Date, Due_By, Completion_Count, Execution_Meta_Data, Updated_On, Live_Session_Id FROM dbo.Lesson_Execution_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.Lesson_Execution_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_Lesson_Execution_DELETED', N'Lesson_Execution_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.Lesson_Execution_DELETED ADD CONSTRAINT
	PK_Lesson_Execution_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT
