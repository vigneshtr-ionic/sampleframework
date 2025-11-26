
/****** Object:  Table [dbo].[User_Certificates]    Script Date: 17/09/19 7:18:26 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[User_Certificates](
	[User_Certificate_Id] [int] IDENTITY(1,1) NOT NULL,
	[User_Id] [int] NOT NULL,
	[Certificate_Type] [int] NOT NULL,
	[Certificate_Entity_Id] [int] NULL,
	[Certificate_Image_Url] [nvarchar](4000) NOT NULL,
	[Issuing_Authority] [nvarchar](500) NOT NULL,
	[Course_Accreditation_Name] [nvarchar](500) NOT NULL,
	[Issued_On] [datetime] NOT NULL,
	[Valid_Until] [datetime] NULL,
	[Updated_On] [datetime] NOT NULL,
	[MetaData] [nvarchar](4000) NOT NULL,
	[Certificate_PDF_Url] [nvarchar](4000) NOT NULL,
 CONSTRAINT [PK_User_Certificates] PRIMARY KEY CLUSTERED 
(
	[User_Certificate_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[User_Certificates] ADD  CONSTRAINT [DF_User_Certificates_Certificate_Url]  DEFAULT ('') FOR [Certificate_Image_Url]
GO

ALTER TABLE [dbo].[User_Certificates] ADD  CONSTRAINT [DF_User_Certificates_Issuing_Authority]  DEFAULT ('') FOR [Issuing_Authority]
GO

ALTER TABLE [dbo].[User_Certificates] ADD  CONSTRAINT [DF_User_Certificates_Course_Accreditation_Name]  DEFAULT ('') FOR [Course_Accreditation_Name]
GO

ALTER TABLE [dbo].[User_Certificates] ADD  CONSTRAINT [DF_User_Certificates_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO

ALTER TABLE [dbo].[User_Certificates] ADD  CONSTRAINT [DF_User_Certificates_MetaData]  DEFAULT ('') FOR [MetaData]
GO

ALTER TABLE [dbo].[User_Certificates] ADD  CONSTRAINT [DF_User_Certificates_Certificate_Image_Url1]  DEFAULT ('') FOR [Certificate_PDF_Url]
GO

ALTER TABLE [dbo].[User_Certificates]  WITH CHECK ADD  CONSTRAINT [FK_User_Certificates_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO

ALTER TABLE [dbo].[User_Certificates] CHECK CONSTRAINT [FK_User_Certificates_Users]
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'1 - Internal Module; 2 - External' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates', @level2type=N'COLUMN',@level2name=N'Certificate_Type'
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Will be equal to Module_Id when Type is 1; Else NULL' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates', @level2type=N'COLUMN',@level2name=N'Certificate_Entity_Id'
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Will be '''' for platform generated; Issuer Name where applicable' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates', @level2type=N'COLUMN',@level2name=N'Issuing_Authority'
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Will be '''' for type 1; Else user specified name' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates', @level2type=N'COLUMN',@level2name=N'Course_Accreditation_Name'
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Will be Module Completion Date for Type 1; Else user specified date' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates', @level2type=N'COLUMN',@level2name=N'Issued_On'
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Will be NULL for Type 1; Else user specified date' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates', @level2type=N'COLUMN',@level2name=N'Valid_Until'
GO

----

/****** Object:  Table [dbo].[User_Certificates_DELETED]    Script Date: 17/09/19 7:22:27 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[User_Certificates_DELETED](
	[User_Certificate_Id] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Certificate_Type] [int] NOT NULL,
	[Certificate_Entity_Id] [int] NULL,
	[Certificate_Image_Url] [nvarchar](4000) NOT NULL,
	[Issuing_Authority] [nvarchar](500) NOT NULL,
	[Course_Accreditation_Name] [nvarchar](500) NOT NULL,
	[Issued_On] [datetime] NOT NULL,
	[Valid_Until] [datetime] NULL,
	[Updated_On] [datetime] NOT NULL,
	[MetaData] [nvarchar](4000) NOT NULL,
	[Certificate_PDF_Url] [nvarchar](4000) NOT NULL,
 CONSTRAINT [PK_User_Certificates_DELETED] PRIMARY KEY CLUSTERED 
(
	[User_Certificate_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[User_Certificates_DELETED] ADD  CONSTRAINT [DF_User_Certificates_DELETED_Certificate_Url]  DEFAULT ('') FOR [Certificate_Image_Url]
GO

ALTER TABLE [dbo].[User_Certificates_DELETED] ADD  CONSTRAINT [DF_User_Certificates_DELETED_Issuing_Authority]  DEFAULT ('') FOR [Issuing_Authority]
GO

ALTER TABLE [dbo].[User_Certificates_DELETED] ADD  CONSTRAINT [DF_User_Certificates_DELETED_Course_Accreditation_Name]  DEFAULT ('') FOR [Course_Accreditation_Name]
GO

ALTER TABLE [dbo].[User_Certificates_DELETED] ADD  CONSTRAINT [DF_User_Certificates_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO

ALTER TABLE [dbo].[User_Certificates_DELETED] ADD  CONSTRAINT [DF_User_Certificates_DELETED_MetaData]  DEFAULT ('') FOR [MetaData]
GO

ALTER TABLE [dbo].[User_Certificates_DELETED] ADD  CONSTRAINT [DF_User_Certificates_DELETED_Certificate_PDF_Url]  DEFAULT ('') FOR [Certificate_PDF_Url]
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'1 - Internal Module; 2 - External' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates_DELETED', @level2type=N'COLUMN',@level2name=N'Certificate_Type'
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Will be equal to Module_Id when Type is 1; Else NULL' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates_DELETED', @level2type=N'COLUMN',@level2name=N'Certificate_Entity_Id'
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Will be '''' for platform generated; Issuer Name where applicable' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates_DELETED', @level2type=N'COLUMN',@level2name=N'Issuing_Authority'
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Will be '''' for type 1; Else user specified name' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates_DELETED', @level2type=N'COLUMN',@level2name=N'Course_Accreditation_Name'
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Will be Module Completion Date for Type 1; Else user specified date' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates_DELETED', @level2type=N'COLUMN',@level2name=N'Issued_On'
GO

EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Will be NULL for Type 1; Else user specified date' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'User_Certificates_DELETED', @level2type=N'COLUMN',@level2name=N'Valid_Until'
GO


