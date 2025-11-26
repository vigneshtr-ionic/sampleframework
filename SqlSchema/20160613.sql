ALTER TABLE dbo.Constants_Role_Permissions ADD
	User_Role_Permission_Segment nvarchar(50) NULL
GO

Update Constants_Role_Permissions set User_Role_Permission_Segment = 'Corporate' where User_Role_Permission_Segment is Null

GO
SET IDENTITY_INSERT [dbo].[Constants_Role_Permissions] ON 

GO

INSERT [dbo].[Constants_Role_Permissions] ([User_Role_Permission_Id], [User_Role_Permission_Name], [User_Role_Permission_Segment]) VALUES (6, N'Create courses and enrol students', N'K12')
GO
INSERT [dbo].[Constants_Role_Permissions] ([User_Role_Permission_Id], [User_Role_Permission_Name], [User_Role_Permission_Segment]) VALUES (7, N'Create lesson plans', N'K12')
GO
INSERT [dbo].[Constants_Role_Permissions] ([User_Role_Permission_Id], [User_Role_Permission_Name], [User_Role_Permission_Segment]) VALUES (8, N'Conduct live sessions', N'K12')
GO
INSERT [dbo].[Constants_Role_Permissions] ([User_Role_Permission_Id], [User_Role_Permission_Name], [User_Role_Permission_Segment]) VALUES (9, N'Grade assessments', N'K12')
GO
INSERT [dbo].[Constants_Role_Permissions] ([User_Role_Permission_Id], [User_Role_Permission_Name], [User_Role_Permission_Segment]) VALUES (10, N'Participate in courses', N'K12')
GO
INSERT [dbo].[Constants_Role_Permissions] ([User_Role_Permission_Id], [User_Role_Permission_Name], [User_Role_Permission_Segment]) VALUES (11, N'View student-specific reporting', N'K12')
GO
INSERT [dbo].[Constants_Role_Permissions] ([User_Role_Permission_Id], [User_Role_Permission_Name], [User_Role_Permission_Segment]) VALUES (12, N'View aggregate reporting', N'K12')
GO
SET IDENTITY_INSERT [dbo].[Constants_Role_Permissions] OFF
GO

/****** Object:  Table [dbo].[Batches]    Script Date: 14-06-2016 14:22:51 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Batches](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Batch_ID] [int] IDENTITY(1,1) NOT NULL,
	[Course_ID] [int] NULL,
	[Batch_Name] [nvarchar](150) NULL,
	[Batch_Created_By] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Batches] PRIMARY KEY CLUSTERED 
(
	[Batch_ID] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Batches_Users_Mapping]    Script Date: 14-06-2016 14:22:51 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Batches_Users_Mapping](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Batch_Id] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Mapping_Created_By] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[User_Engagement_Type] [int] NULL,
 CONSTRAINT [PK_Batches_Users_Mapping] PRIMARY KEY CLUSTERED 
(
	[Batch_Id] ASC,
	[User_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Courses]    Script Date: 14-06-2016 14:22:51 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Courses](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Course_Id] [int] IDENTITY(1,1) NOT NULL,
	[Course_Name] [nvarchar](150) NULL,
	[Teachers_Count] [int] NOT NULL,
	[Learners_Count] [int] NOT NULL,
	[Course_Image_URL] [nvarchar](500) NULL,
	[Course_Created_By] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Courses] PRIMARY KEY CLUSTERED 
(
	[Course_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
ALTER TABLE [dbo].[Batches] ADD  CONSTRAINT [DF_Batches_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Batches_Users_Mapping] ADD  CONSTRAINT [DF_Batches_Users_Mapping_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Courses] ADD  CONSTRAINT [DF_Table_1_Skill_Masters_Count]  DEFAULT ((0)) FOR [Teachers_Count]
GO
ALTER TABLE [dbo].[Courses] ADD  CONSTRAINT [DF_Table_1_Skill_Learners_Count]  DEFAULT ((0)) FOR [Learners_Count]
GO
ALTER TABLE [dbo].[Courses] ADD  CONSTRAINT [DF_Courses_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Batches]  WITH CHECK ADD  CONSTRAINT [FK_Batches_Courses] FOREIGN KEY([Course_ID])
REFERENCES [dbo].[Courses] ([Course_Id])
GO
ALTER TABLE [dbo].[Batches] CHECK CONSTRAINT [FK_Batches_Courses]
GO
ALTER TABLE [dbo].[Batches]  WITH CHECK ADD  CONSTRAINT [FK_Batches_Users] FOREIGN KEY([Batch_Created_By])
REFERENCES [dbo].[Users] ([User_Id])
GO
ALTER TABLE [dbo].[Batches] CHECK CONSTRAINT [FK_Batches_Users]
GO
ALTER TABLE [dbo].[Batches_Users_Mapping]  WITH CHECK ADD  CONSTRAINT [FK_Batches_Users_Mapping_Batches] FOREIGN KEY([Batch_Id])
REFERENCES [dbo].[Batches] ([Batch_ID])
GO
ALTER TABLE [dbo].[Batches_Users_Mapping] CHECK CONSTRAINT [FK_Batches_Users_Mapping_Batches]
GO
ALTER TABLE [dbo].[Batches_Users_Mapping]  WITH CHECK ADD  CONSTRAINT [FK_Batches_Users_Mapping_Batches_Users_Mapping] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO
ALTER TABLE [dbo].[Batches_Users_Mapping] CHECK CONSTRAINT [FK_Batches_Users_Mapping_Batches_Users_Mapping]
GO
