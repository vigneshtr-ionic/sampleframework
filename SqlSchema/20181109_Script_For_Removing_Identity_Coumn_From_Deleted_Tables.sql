-- Batches_DELETED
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
CREATE TABLE dbo.Tmp_Batches_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	Batch_ID int NOT NULL,
	Course_Id int NOT NULL,
	Batch_Name nvarchar(250) NOT NULL,
	Batch_Created_By int NOT NULL,
	Updated_On datetime NOT NULL,
	Batch_End_Date datetime NULL
	)  ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_Batches_DELETED SET (LOCK_ESCALATION = TABLE)
GO
IF EXISTS(SELECT * FROM dbo.Batches_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_Batches_DELETED (Batch_ID, Course_Id, Batch_Name, Batch_Created_By, Updated_On, Batch_End_Date)
		SELECT Batch_ID, Course_Id, Batch_Name, Batch_Created_By, Updated_On, Batch_End_Date FROM dbo.Batches_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.Batches_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_Batches_DELETED', N'Batches_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.Batches_DELETED ADD CONSTRAINT
	PK_Batches_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT

GO

-- BuzzPost_Attachment_Pages_DELETED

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
CREATE TABLE dbo.Tmp_BuzzPost_Attachment_Pages_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	BuzzPost_Id int NOT NULL,
	Attachment_Id int NOT NULL,
	Page_Sequence int NOT NULL,
	Page_Url nvarchar(500) NOT NULL,
	Page_Size nvarchar(100) NOT NULL,
	Updated_On datetime NOT NULL
	)  ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_BuzzPost_Attachment_Pages_DELETED SET (LOCK_ESCALATION = TABLE)
GO
IF EXISTS(SELECT * FROM dbo.BuzzPost_Attachment_Pages_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_BuzzPost_Attachment_Pages_DELETED (BuzzPost_Id, Attachment_Id, Page_Sequence, Page_Url, Page_Size, Updated_On)
		SELECT BuzzPost_Id, Attachment_Id, Page_Sequence, Page_Url, Page_Size, Updated_On FROM dbo.BuzzPost_Attachment_Pages_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.BuzzPost_Attachment_Pages_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_BuzzPost_Attachment_Pages_DELETED', N'BuzzPost_Attachment_Pages_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.BuzzPost_Attachment_Pages_DELETED ADD CONSTRAINT
	PK_BuzzPost_Attachment_Pages_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT

GO


-- BuzzPost_Attachments_DELETED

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
ALTER TABLE dbo.BuzzPost_Attachments_DELETED
	DROP CONSTRAINT DF_BuzzPost_Attachments_DELETED_Is_Downloadable
GO
CREATE TABLE dbo.Tmp_BuzzPost_Attachments_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	BuzzPost_Id int NOT NULL,
	Attachment_Id int NOT NULL,
	Orginal_File_Url nvarchar(500) NOT NULL,
	File_Extn nvarchar(50) NOT NULL,
	Attachment_MetaData nvarchar(MAX) NULL,
	Updated_On datetime NOT NULL,
	Is_Downloadable bit NOT NULL
	)  ON [PRIMARY]
	 TEXTIMAGE_ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_BuzzPost_Attachments_DELETED SET (LOCK_ESCALATION = TABLE)
GO
ALTER TABLE dbo.Tmp_BuzzPost_Attachments_DELETED ADD CONSTRAINT
	DF_BuzzPost_Attachments_DELETED_Is_Downloadable DEFAULT ((1)) FOR Is_Downloadable
GO
IF EXISTS(SELECT * FROM dbo.BuzzPost_Attachments_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_BuzzPost_Attachments_DELETED (BuzzPost_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Updated_On, Is_Downloadable)
		SELECT BuzzPost_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Updated_On, Is_Downloadable FROM dbo.BuzzPost_Attachments_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.BuzzPost_Attachments_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_BuzzPost_Attachments_DELETED', N'BuzzPost_Attachments_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.BuzzPost_Attachments_DELETED ADD CONSTRAINT
	PK_BuzzPost_Attachments_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT

GO

-- BuzzPost_Comments_DELETED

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
ALTER TABLE dbo.BuzzPost_Comments_DELETED
	DROP CONSTRAINT DF_BuzzPost_Comments_DELETED_Reply_To_Comment_Id
GO
ALTER TABLE dbo.BuzzPost_Comments_DELETED
	DROP CONSTRAINT DF_BuzzPost_Comments_DELETED_Reply_Count
GO
ALTER TABLE dbo.BuzzPost_Comments_DELETED
	DROP CONSTRAINT DF_BuzzPost_Comments_DELETED_Commented_On
GO
CREATE TABLE dbo.Tmp_BuzzPost_Comments_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	BuzzPost_Id int NOT NULL,
	View_Id int NOT NULL,
	Comment_Id int NOT NULL,
	Text_Comment nvarchar(MAX) NULL,
	Video_Comment nvarchar(MAX) NULL,
	Audio_Comment nvarchar(MAX) NULL,
	Updated_On datetime NOT NULL,
	Reply_To_Comment_Id int NOT NULL,
	Reply_Count int NOT NULL,
	Commented_On datetime NOT NULL
	)  ON [PRIMARY]
	 TEXTIMAGE_ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_BuzzPost_Comments_DELETED SET (LOCK_ESCALATION = TABLE)
GO
ALTER TABLE dbo.Tmp_BuzzPost_Comments_DELETED ADD CONSTRAINT
	DF_BuzzPost_Comments_DELETED_Reply_To_Comment_Id DEFAULT ((0)) FOR Reply_To_Comment_Id
GO
ALTER TABLE dbo.Tmp_BuzzPost_Comments_DELETED ADD CONSTRAINT
	DF_BuzzPost_Comments_DELETED_Reply_Count DEFAULT ((0)) FOR Reply_Count
GO
ALTER TABLE dbo.Tmp_BuzzPost_Comments_DELETED ADD CONSTRAINT
	DF_BuzzPost_Comments_DELETED_Commented_On DEFAULT (getutcdate()) FOR Commented_On
GO
IF EXISTS(SELECT * FROM dbo.BuzzPost_Comments_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_BuzzPost_Comments_DELETED (BuzzPost_Id, View_Id, Comment_Id, Text_Comment, Video_Comment, Audio_Comment, Updated_On, Reply_To_Comment_Id, Reply_Count, Commented_On)
		SELECT BuzzPost_Id, View_Id, Comment_Id, Text_Comment, Video_Comment, Audio_Comment, Updated_On, Reply_To_Comment_Id, Reply_Count, Commented_On FROM dbo.BuzzPost_Comments_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.BuzzPost_Comments_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_BuzzPost_Comments_DELETED', N'BuzzPost_Comments_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.BuzzPost_Comments_DELETED ADD CONSTRAINT
	PK_BuzzPost_Comments_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT

GO


-- BuzzPost_Views_DELETED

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
CREATE TABLE dbo.Tmp_BuzzPost_Views_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	BuzzPost_Id int NOT NULL,
	User_Id int NOT NULL,
	View_Id int NOT NULL,
	Viewed_On datetime NOT NULL,
	Session_Identifier nvarchar(100) NOT NULL,
	Updated_On datetime NOT NULL
	)  ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_BuzzPost_Views_DELETED SET (LOCK_ESCALATION = TABLE)
GO
IF EXISTS(SELECT * FROM dbo.BuzzPost_Views_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_BuzzPost_Views_DELETED (BuzzPost_Id, User_Id, View_Id, Viewed_On, Session_Identifier, Updated_On)
		SELECT BuzzPost_Id, User_Id, View_Id, Viewed_On, Session_Identifier, Updated_On FROM dbo.BuzzPost_Views_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.BuzzPost_Views_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_BuzzPost_Views_DELETED', N'BuzzPost_Views_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.BuzzPost_Views_DELETED ADD CONSTRAINT
	PK_BuzzPost_Views_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT

GO


-- Classes_DELETED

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
CREATE TABLE dbo.Tmp_Classes_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	Class_Id int NOT NULL,
	Live_Session_Id int NOT NULL,
	Class_Description nvarchar(500) NOT NULL,
	Is_Master_Copy bit NOT NULL,
	Updated_On datetime NOT NULL
	)  ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_Classes_DELETED SET (LOCK_ESCALATION = TABLE)
GO
IF EXISTS(SELECT * FROM dbo.Classes_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_Classes_DELETED (Class_Id, Live_Session_Id, Class_Description, Is_Master_Copy, Updated_On)
		SELECT Class_Id, Live_Session_Id, Class_Description, Is_Master_Copy, Updated_On FROM dbo.Classes_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.Classes_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_Classes_DELETED', N'Classes_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.Classes_DELETED ADD CONSTRAINT
	PK_Classes_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT


GO


-- Courses_DELETED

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
ALTER TABLE dbo.Courses_DELETED
	DROP CONSTRAINT DF_Courses_DELETED_Lessons_Count
GO
CREATE TABLE dbo.Tmp_Courses_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	Program_Id int NOT NULL,
	Course_Id int NOT NULL,
	Course_Name nvarchar(250) NOT NULL,
	Course_Image_URL nvarchar(250) NOT NULL,
	Course_Created_By int NOT NULL,
	Updated_On datetime NOT NULL,
	Lessons_Count int NOT NULL,
	Course_URL nvarchar(1000) NULL
	)  ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_Courses_DELETED SET (LOCK_ESCALATION = TABLE)
GO
ALTER TABLE dbo.Tmp_Courses_DELETED ADD CONSTRAINT
	DF_Courses_DELETED_Lessons_Count DEFAULT ((0)) FOR Lessons_Count
GO
IF EXISTS(SELECT * FROM dbo.Courses_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_Courses_DELETED (Program_Id, Course_Id, Course_Name, Course_Image_URL, Course_Created_By, Updated_On, Lessons_Count, Course_URL)
		SELECT Program_Id, Course_Id, Course_Name, Course_Image_URL, Course_Created_By, Updated_On, Lessons_Count, Course_URL FROM dbo.Courses_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.Courses_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_Courses_DELETED', N'Courses_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.Courses_DELETED ADD CONSTRAINT
	PK_Courses_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT


GO


-- Lesson_Plans_DELETED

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
ALTER TABLE dbo.Lesson_Plans_DELETED
	DROP CONSTRAINT DF_Lesson_Plans_DELETED_Item_Sequence
GO
ALTER TABLE dbo.Lesson_Plans_DELETED
	DROP CONSTRAINT DF_Lesson_Plans_DELETED_Is_Personalised
GO
CREATE TABLE dbo.Tmp_Lesson_Plans_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	Lesson_Id int NOT NULL,
	Topic_Id int NOT NULL,
	Plan_Item_Key int NOT NULL,
	Item_Type int NOT NULL,
	Item_Id int NOT NULL,
	Is_Launched bit NOT NULL,
	Item_Meta_Data nvarchar(MAX) NOT NULL,
	Updated_On datetime NOT NULL,
	Item_Sequence int NOT NULL,
	Item_Group_Name nvarchar(500) NULL,
	Is_Personalised bit NOT NULL
	)  ON [PRIMARY]
	 TEXTIMAGE_ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_Lesson_Plans_DELETED SET (LOCK_ESCALATION = TABLE)
GO
ALTER TABLE dbo.Tmp_Lesson_Plans_DELETED ADD CONSTRAINT
	DF_Lesson_Plans_DELETED_Item_Sequence DEFAULT ((0)) FOR Item_Sequence
GO
ALTER TABLE dbo.Tmp_Lesson_Plans_DELETED ADD CONSTRAINT
	DF_Lesson_Plans_DELETED_Is_Personalised DEFAULT ((0)) FOR Is_Personalised
GO
IF EXISTS(SELECT * FROM dbo.Lesson_Plans_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_Lesson_Plans_DELETED (Lesson_Id, Topic_Id, Plan_Item_Key, Item_Type, Item_Id, Is_Launched, Item_Meta_Data, Updated_On, Item_Sequence, Item_Group_Name, Is_Personalised)
		SELECT Lesson_Id, Topic_Id, Plan_Item_Key, Item_Type, Item_Id, Is_Launched, Item_Meta_Data, Updated_On, Item_Sequence, Item_Group_Name, Is_Personalised FROM dbo.Lesson_Plans_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.Lesson_Plans_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_Lesson_Plans_DELETED', N'Lesson_Plans_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.Lesson_Plans_DELETED ADD CONSTRAINT
	PK_Lesson_Plans_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT

GO

-- Lesson_Topics_DELETED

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
ALTER TABLE dbo.Lesson_Topics_DELETED
	DROP CONSTRAINT DF_Lesson_Topics_DELETED_Topic_Sequence
GO
CREATE TABLE dbo.Tmp_Lesson_Topics_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	Lesson_Id int NOT NULL,
	Topic_Id int NOT NULL,
	Topic_Description nvarchar(500) NOT NULL,
	Topic_Created_By int NOT NULL,
	Updated_On datetime NOT NULL,
	Topic_Sequence int NOT NULL
	)  ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_Lesson_Topics_DELETED SET (LOCK_ESCALATION = TABLE)
GO
ALTER TABLE dbo.Tmp_Lesson_Topics_DELETED ADD CONSTRAINT
	DF_Lesson_Topics_DELETED_Topic_Sequence DEFAULT ((0)) FOR Topic_Sequence
GO
IF EXISTS(SELECT * FROM dbo.Lesson_Topics_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_Lesson_Topics_DELETED (Lesson_Id, Topic_Id, Topic_Description, Topic_Created_By, Updated_On, Topic_Sequence)
		SELECT Lesson_Id, Topic_Id, Topic_Description, Topic_Created_By, Updated_On, Topic_Sequence FROM dbo.Lesson_Topics_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.Lesson_Topics_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_Lesson_Topics_DELETED', N'Lesson_Topics_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.Lesson_Topics_DELETED ADD CONSTRAINT
	PK_Lesson_Topics_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT


GO

-- Lessons_DELETED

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
ALTER TABLE dbo.Lessons_DELETED
	DROP CONSTRAINT DF_Lessons_DELETED_Lesson_Sequence
GO
ALTER TABLE dbo.Lessons_DELETED
	DROP CONSTRAINT DF_Lessons_DELETED_Is_Master_Lesson
GO
CREATE TABLE dbo.Tmp_Lessons_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	Course_Id int NOT NULL,
	Lesson_Id int NOT NULL,
	Lesson_Name nvarchar(200) NOT NULL,
	Lesson_Created_By int NOT NULL,
	Updated_On datetime NOT NULL,
	Lesson_Sequence int NOT NULL,
	Is_Master_Lesson bit NOT NULL
	)  ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_Lessons_DELETED SET (LOCK_ESCALATION = TABLE)
GO
ALTER TABLE dbo.Tmp_Lessons_DELETED ADD CONSTRAINT
	DF_Lessons_DELETED_Lesson_Sequence DEFAULT ((0)) FOR Lesson_Sequence
GO
ALTER TABLE dbo.Tmp_Lessons_DELETED ADD CONSTRAINT
	DF_Lessons_DELETED_Is_Master_Lesson DEFAULT ((1)) FOR Is_Master_Lesson
GO
IF EXISTS(SELECT * FROM dbo.Lessons_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_Lessons_DELETED (Course_Id, Lesson_Id, Lesson_Name, Lesson_Created_By, Updated_On, Lesson_Sequence, Is_Master_Lesson)
		SELECT Course_Id, Lesson_Id, Lesson_Name, Lesson_Created_By, Updated_On, Lesson_Sequence, Is_Master_Lesson FROM dbo.Lessons_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.Lessons_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_Lessons_DELETED', N'Lessons_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.Lessons_DELETED ADD CONSTRAINT
	PK_Lessons_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT

GO


-- Topic_Objectives_DELETED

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
CREATE TABLE dbo.Tmp_Topic_Objectives_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	Topic_Id int NOT NULL,
	Objective_Id int NOT NULL,
	Objective_Description nvarchar(250) NOT NULL,
	Updated_On datetime NOT NULL
	)  ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_Topic_Objectives_DELETED SET (LOCK_ESCALATION = TABLE)
GO
IF EXISTS(SELECT * FROM dbo.Topic_Objectives_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_Topic_Objectives_DELETED (Topic_Id, Objective_Id, Objective_Description, Updated_On)
		SELECT Topic_Id, Objective_Id, Objective_Description, Updated_On FROM dbo.Topic_Objectives_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.Topic_Objectives_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_Topic_Objectives_DELETED', N'Topic_Objectives_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.Topic_Objectives_DELETED ADD CONSTRAINT
	PK_Topic_Objectives_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT

GO


-- User_Restricted_Devices_DELETED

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
ALTER TABLE dbo.User_Restricted_Devices_DELETED
	DROP CONSTRAINT DF_User_Restricted_Devices_DELETED_Updated_On
GO
CREATE TABLE dbo.Tmp_User_Restricted_Devices_DELETED
	(
	Global_Row_Id timestamp NOT NULL,
	Device_Restriction_Id int NOT NULL,
	User_Id int NOT NULL,
	Device_Id nvarchar(250) NULL,
	Updated_On datetime NOT NULL,
	Device_Type nvarchar(250) NULL,
	User_Agent_String nvarchar(500) NULL
	)  ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_User_Restricted_Devices_DELETED SET (LOCK_ESCALATION = TABLE)
GO
ALTER TABLE dbo.Tmp_User_Restricted_Devices_DELETED ADD CONSTRAINT
	DF_User_Restricted_Devices_DELETED_Updated_On DEFAULT (getutcdate()) FOR Updated_On
GO
IF EXISTS(SELECT * FROM dbo.User_Restricted_Devices_DELETED)
	 EXEC('INSERT INTO dbo.Tmp_User_Restricted_Devices_DELETED (Device_Restriction_Id, User_Id, Device_Id, Updated_On, Device_Type, User_Agent_String)
		SELECT Device_Restriction_Id, User_Id, Device_Id, Updated_On, Device_Type, User_Agent_String FROM dbo.User_Restricted_Devices_DELETED WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.User_Restricted_Devices_DELETED
GO
EXECUTE sp_rename N'dbo.Tmp_User_Restricted_Devices_DELETED', N'User_Restricted_Devices_DELETED', 'OBJECT' 
GO
ALTER TABLE dbo.User_Restricted_Devices_DELETED ADD CONSTRAINT
	PK_User_Restricted_Devices_DELETED PRIMARY KEY CLUSTERED 
	(
	Global_Row_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
COMMIT

GO