SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
IF OBJECT_ID('[dbo].[Session_Instructors]', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Session_Instructors] (
		[Session_Id] [int] NOT NULL,
		[Instructor_Id] [int] NOT NULL,
		[Type] NVARCHAR(100) NOT NULL,
		[Attendance_Percentage] [decimal](5, 2) NULL,
		[Created_By] [int] NOT NULL,
		[Created_On] [datetime] NOT NULL DEFAULT (GETUTCDATE()),
		[Updated_By] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL DEFAULT (GETUTCDATE()),
	) ON [PRIMARY]

	--Add primary key to Session_Instructors table
	ALTER TABLE Session_Instructors
	ADD CONSTRAINT PK_Session_Instructors PRIMARY KEY ([Session_Id], Instructor_Id);

	-- Foreign Key: Session_Id → Batch_Sessions.Session_Id
	ALTER TABLE [dbo].[Session_Instructors] WITH CHECK
	ADD CONSTRAINT [FK_Session_Instructors_Batch_Sessions]
	FOREIGN KEY ([Session_Id])
	REFERENCES [dbo].[Batch_Sessions] ([Module_SessionRecord_Id])

END
GO
IF OBJECT_ID('[dbo].[Session_Instructors_DELETED]', 'U') IS NULL
BEGIN

	CREATE TABLE [dbo].[Session_Instructors_DELETED] (
		[Session_Id] [int] NOT NULL,
		[Instructor_Id] [int] NOT NULL,
		[Type] NVARCHAR(100) NOT NULL,
		[Attendance_Percentage] [decimal](5, 2) NULL,
		[Created_By] [int] NOT NULL,
		[Created_On] [datetime] NOT NULL DEFAULT (GETUTCDATE()),
		[Updated_By] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL DEFAULT (GETUTCDATE()),
	) ON [PRIMARY]
END
GO