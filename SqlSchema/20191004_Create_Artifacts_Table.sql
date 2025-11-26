/****** Object:  Table [dbo].[Artifacts]    Script Date: 04-10-2019 13:37:53 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[Artifacts](
	[Artifact_Id] [nvarchar](100) NOT NULL,
	[Rating] [decimal](2, 1) NULL,
	[Views] [bigint] NOT NULL,
	[Unique_Views] [bigint] NOT NULL,
	[Total_Time_Spent] [bigint] NULL,
	[Meta_Data] [nvarchar](max) NULL,
	[Update_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Artifacts] PRIMARY KEY CLUSTERED 
(
	[Artifact_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[Artifacts] ADD  CONSTRAINT [DF_Artifacts_Views]  DEFAULT ((0)) FOR [Views]
GO

ALTER TABLE [dbo].[Artifacts] ADD  CONSTRAINT [DF_Artifacts_Unique_Views]  DEFAULT ((0)) FOR [Unique_Views]
GO

ALTER TABLE [dbo].[Artifacts] ADD  CONSTRAINT [DF_Artifacts_Update_On]  DEFAULT (getutcdate()) FOR [Update_On]
GO


