/****** Object:  Table [dbo].[Learner_Artifact_Analytics]    Script Date: 11-09-2019 17:22:34 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[Learner_Artifact_Analytics](
	[Artifact_Analytics_Id] [bigint] IDENTITY(1,1) NOT NULL,
	[Artifact_Id] [nvarchar](100) NOT NULL,
	[User_Id] [bigint] NOT NULL,
	[Viewed_On] [datetime] NOT NULL,
	[Time_Spent] [bigint] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Learner_Artifact_Analytics] PRIMARY KEY CLUSTERED 
(
	[Artifact_Analytics_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[Learner_Artifact_Analytics] ADD  CONSTRAINT [DF_Learner_Artifact_Analytics_Viewed_On]  DEFAULT (getdate()) FOR [Viewed_On]
GO

ALTER TABLE [dbo].[Learner_Artifact_Analytics] ADD  CONSTRAINT [DF_Learner_Artifact_Analytics_Time_Spent]  DEFAULT ((0)) FOR [Time_Spent]
GO

ALTER TABLE [dbo].[Learner_Artifact_Analytics] ADD  CONSTRAINT [DF_Learner_Artifact_Analytics_Updated_On]  DEFAULT (getdate()) FOR [Updated_On]
GO


