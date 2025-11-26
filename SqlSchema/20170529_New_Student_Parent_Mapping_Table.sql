/****** Object:  Table [dbo].[Student_Parent_Mapping]    Script Date: 29-05-2017 23:54:14 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Student_Parent_Mapping](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Student_User_Id] [int] NOT NULL,
	[Parent_User_Id] [int] NOT NULL,
	[Mapped_On] [datetime] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Student_Parent_Mapping] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO
/****** Object:  Table [dbo].[Student_Parent_Mapping_DELETED]    Script Date: 29-05-2017 23:54:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Student_Parent_Mapping_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Student_User_Id] [int] NOT NULL,
	[Parent_User_Id] [int] NOT NULL,
	[Mapped_On] [datetime] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Student_Parent_Mapping_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Student_Parent_Mapping] ADD  CONSTRAINT [DF_Student_Parent_Mapping_Mapped_On]  DEFAULT (getutcdate()) FOR [Mapped_On]
GO
ALTER TABLE [dbo].[Student_Parent_Mapping] ADD  CONSTRAINT [DF_Student_Parent_Mapping_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Student_Parent_Mapping_DELETED] ADD  CONSTRAINT [DF_Student_Parent_Mapping_DELETED_Mapped_On]  DEFAULT (getutcdate()) FOR [Mapped_On]
GO
ALTER TABLE [dbo].[Student_Parent_Mapping_DELETED] ADD  CONSTRAINT [DF_Student_Parent_Mapping_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Student_Parent_Mapping]  WITH CHECK ADD  CONSTRAINT [FK_Student_Parent_Mapping_ParentUsers] FOREIGN KEY([Parent_User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO
ALTER TABLE [dbo].[Student_Parent_Mapping] CHECK CONSTRAINT [FK_Student_Parent_Mapping_ParentUsers]
GO
ALTER TABLE [dbo].[Student_Parent_Mapping]  WITH CHECK ADD  CONSTRAINT [FK_Student_Parent_Mapping_StudentUsers] FOREIGN KEY([Student_User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO
ALTER TABLE [dbo].[Student_Parent_Mapping] CHECK CONSTRAINT [FK_Student_Parent_Mapping_StudentUsers]
GO
