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
ALTER TABLE dbo.BuzzPosts_DELETED
	DROP CONSTRAINT DF_BuzzPosts_DELETED_Text_Reply_Count
GO
ALTER TABLE dbo.BuzzPosts_DELETED
	DROP CONSTRAINT DF_BuzzPosts_DELETED_Status
GO
CREATE TABLE dbo.Tmp_BuzzPosts_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	BuzzPost_Id int NOT NULL,
	Created_By int NOT NULL,
	BuzzPost_Content nvarchar(MAX) NOT NULL,
	BuzzPost_Share_Type int NOT NULL,
	Buzz_Context_Type int NOT NULL,
	Buzz_Context_Id int NOT NULL,
	View_Count int NOT NULL,
	Audio_Reply_Count int NOT NULL,
	Video_Reply_Count int NOT NULL,
	Created_On datetime NOT NULL,
	Updated_On datetime NOT NULL,
	Text_Reply_Count int NOT NULL,
	Status int NOT NULL
	)  ON [PRIMARY]
	 TEXTIMAGE_ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_BuzzPosts_DELETED SET (LOCK_ESCALATION = TABLE)
GO
DECLARE @v sql_variant 
SET @v = N'1 - Draft, 2 - Published'
EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'Tmp_BuzzPosts_DELETED', N'COLUMN', N'Status'
GO
ALTER TABLE dbo.Tmp_BuzzPosts_DELETED ADD CONSTRAINT
	DF_BuzzPosts_DELETED_Text_Reply_Count DEFAULT ((0)) FOR Text_Reply_Count
GO
ALTER TABLE dbo.Tmp_BuzzPosts_DELETED ADD CONSTRAINT
	DF_BuzzPosts_DELETED_Status DEFAULT ((1)) FOR Status
GO
IF EXISTS(SELECT * FROM dbo.BuzzPosts_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_BuzzPosts_DELETED (BuzzPost_Id, Created_By, BuzzPost_Content, BuzzPost_Share_Type, Buzz_Context_Type, Buzz_Context_Id, View_Count, Audio_Reply_Count, Video_Reply_Count, Created_On, Updated_On, Text_Reply_Count, Status)
		SELECT BuzzPost_Id, Created_By, BuzzPost_Content, BuzzPost_Share_Type, Buzz_Context_Type, Buzz_Context_Id, View_Count, Audio_Reply_Count, Video_Reply_Count, Created_On, Updated_On, Text_Reply_Count, Status FROM dbo.BuzzPosts_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.BuzzPosts_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_BuzzPosts_DELETED', N'BuzzPosts_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.BuzzPosts_DELETED ADD CONSTRAINT
	PK_BuzzPosts_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT


