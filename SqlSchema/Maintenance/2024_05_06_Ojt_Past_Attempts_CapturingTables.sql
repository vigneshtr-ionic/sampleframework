

-------------------OJT_Responses_Histories Table Creation--------------------------------------
GO
IF OBJECT_ID('dbo.OJT_Responses_Histories', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_Responses_Histories](
		[OJT_Id] INT NOT NULL,
		[Attempt_Number] INT NOT NULL,
		[Evaluation_Response_Id] [bigint] NOT NULL,
		[Evaluation_Id] [int] NULL,
		[Evaluation_Run_Id] [int] NULL,
		[Evaluator_User_Id] [int] NULL,
		[Evaluatee_User_Id] [int] NULL,
		[Evaluation_Question_Id] [int] NULL,
		[Points] [decimal](18, 5) NULL,
		[Yes_Or_No] [bit] NULL,
		[Choice] [nvarchar](max) NULL,
		[Response_Text] [nvarchar](max) NULL,
		[Updated_On] [datetime] NOT NULL DEFAULT (GETUTCDATE())
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO


ALTER TABLE [dbo].[OJT_Responses_Histories]  WITH CHECK ADD FOREIGN KEY([Evaluation_Run_Id])
REFERENCES [dbo].[Evaluation_Runs] ([Evaluation_Run_Id])


ALTER TABLE [dbo].[OJT_Responses_Histories]  WITH CHECK ADD FOREIGN KEY([Evaluator_User_Id])
REFERENCES [dbo].[Users] ([User_Id])


ALTER TABLE [dbo].[OJT_Responses_Histories]  WITH CHECK ADD FOREIGN KEY([Evaluatee_User_Id])
REFERENCES [dbo].[Users] ([User_Id])


ALTER TABLE [dbo].[OJT_Responses_Histories]  WITH CHECK ADD FOREIGN KEY([Evaluation_Id])
REFERENCES [dbo].[Evaluations] ([Evaluation_Id])

GO
-------------------OJT_File_Attachment_Histories Table Creation--------------------------------------

GO
IF OBJECT_ID('dbo.OJT_File_Attachment_Histories', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_File_Attachment_Histories](
		[Global_Row_Id] timestamp NOT NULL,
		[OJT_Id] INT NOT NULL,
		[Attachment_Context_Type] [int] NOT NULL,
		[Attachment_Context_Id] [int] NOT NULL,
		[Attachment_Id] [int] NOT NULL PRIMARY KEY,
		[Orginal_File_Url] [nvarchar](500) NOT NULL,
		[File_Extn] [nvarchar](50) NOT NULL,
		[Attachment_MetaData] [nvarchar](max) NULL,
		[Is_Downloadable] [bit] NOT NULL DEFAULT(1),
		[Updated_On] [datetime] NOT NULL DEFAULT(getutcdate()),
		[Uploaded_By] [int] NOT NULL,
		) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END

GO

ALTER TABLE [dbo].[OJT_File_Attachment_Histories]  WITH CHECK ADD  CONSTRAINT [FK_OJT_File_Attachments_Users] FOREIGN KEY([Uploaded_By])
REFERENCES [dbo].[Users] ([User_Id])

GO

