/****** Object:  Table [dbo].[Artifact_Audiences_DELETED]    Script Date: 17-09-2019 14:31:55 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[Artifact_Audiences_DELETED](
	[Artifact_Id] [nvarchar](100) NOT NULL,
	[User_Id] [bigint] NOT NULL,
	[Enrolled_On] [datetime] NOT NULL,
	[Cumulative_Time_Spent] [bigint] NOT NULL,
	[Associated_Disprz_Skills] [nvarchar](max) NULL,
	[Client_Skill_Id] [bigint] NULL,
	[Rating] [int] NULL,
	[Comments] [nvarchar](max) NULL,
	[Is_Complete] [bit] NULL,
	[Completed_On] [datetime] NULL,
	[Percentage_Completion] [int] NULL,
	[Meta_Data] [nvarchar](max) NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Artifact_Audiences_DELETED] PRIMARY KEY CLUSTERED 
(
	[Artifact_Id] ASC,
	[User_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[Artifact_Audiences_DELETED] ADD  CONSTRAINT [DF_Artifact_Audiences_DELETED_Enrolled_On]  DEFAULT (getutcdate()) FOR [Enrolled_On]
GO

ALTER TABLE [dbo].[Artifact_Audiences_DELETED] ADD  CONSTRAINT [DF_Artifact_Audiences_DELETED_Cumulative_Time_Spent]  DEFAULT ((0)) FOR [Cumulative_Time_Spent]
GO

ALTER TABLE [dbo].[Artifact_Audiences_DELETED] ADD  CONSTRAINT [DF_Artifact_Audiences_DELETED_Is_Complete]  DEFAULT ((0)) FOR [Is_Complete]
GO

ALTER TABLE [dbo].[Artifact_Audiences_DELETED] ADD  CONSTRAINT [DF_Artifact_Audiences_DELETED_Percentage_Completion]  DEFAULT ((0)) FOR [Percentage_Completion]
GO

ALTER TABLE [dbo].[Artifact_Audiences_DELETED] ADD  CONSTRAINT [DF_Artifact_Audiences_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO


