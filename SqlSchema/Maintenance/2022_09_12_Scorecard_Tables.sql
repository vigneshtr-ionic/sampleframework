/****** Object:  Table [dbo].[ScoreCards]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('Scorecards'))
BEGIN
	CREATE TABLE [dbo].[ScoreCards](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Entity_Id] [int] NOT NULL,
	[ScoreCard_Id] [int] IDENTITY(1,1) NOT NULL,
	[Entity_Type] [int] NOT NULL,
	[ScoreCard_Name] [nvarchar](200) NOT NULL,
	[Status] [int] NOT NULL,
	[Last_Run_Date] [datetime] NULL,
	[Updated_On] [datetime] NOT NULL,
	[Scorecard_Certificate_HTML_Template] [nvarchar](500) NULL,
	[Pass_Criteria_Score] [decimal](18, 2) NULL,
	[ScoreCard_MetaData] [nvarchar](1000) NULL,
 CONSTRAINT [PK_ScoreCards] PRIMARY KEY CLUSTERED 
(
	[ScoreCard_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[ScoreCard_Components]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('ScoreCard_Components'))
BEGIN
	CREATE TABLE [dbo].[ScoreCard_Components](
	[Global_Row_Id] [timestamp] NOT NULL,
	[ScoreCard_Id] [int] NOT NULL,
	[Component_Id] [int] NOT NULL,
	[Component_Type] [int] NOT NULL,
	[Weightage] [float] NOT NULL,
	[Threshold] [float] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[Component_Name] [nvarchar](500) NOT NULL,
	[Component_MetaData] [nvarchar](max) NOT NULL,
	[Max_Points] [float] NOT NULL,
	[Parent_Component_Id] [int] NOT NULL,
	[Order_No] [int] NOT NULL,
 CONSTRAINT [PK_ScoreCard_Components] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[ScoreCard_Container_Component]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('ScoreCard_Container_Component'))
BEGIN
	CREATE TABLE [dbo].[ScoreCard_Container_Component](
		[Global_Row_Id] [timestamp] NOT NULL,
		[ScoreCard_Id] [int] NOT NULL,
		[Container_Component_Id] [int] IDENTITY(1,1) NOT NULL,
		[Container_Component_Name] [nvarchar](500) NOT NULL,
		[Max_Points] [float] NOT NULL,
		[Container_Component_MetaData] [nvarchar](max) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
		[Is_Custom] [int] NULL,
	 CONSTRAINT [PK_ScoreCard_Container_Component] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[ScoreCard_Custom_Component_User_Scores]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('ScoreCard_Custom_Component_User_Scores'))
BEGIN
	CREATE TABLE [dbo].[ScoreCard_Custom_Component_User_Scores](
		[Global_Row_Id] [timestamp] NOT NULL,
		[ScoreCard_Id] [int] NOT NULL,
		[Custom_Component_Id] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[User_Score] [float] NOT NULL,
		[Score_Metadata] [nvarchar](max) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_ScoreCard_Custom_Component_User_Scores] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[Scorecard_Templates]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('Scorecard_Templates'))
BEGIN
	CREATE TABLE [dbo].[Scorecard_Templates](
		[Template_Id] [int] IDENTITY(1,1) NOT NULL,
		[Template_Name] [nvarchar](1000) NULL,
		[Template_Url_Path] [nvarchar](1000) NULL,
		[Template_MetaData] [nvarchar](max) NULL
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[ScoreCard_User_Component_Score]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('ScoreCard_User_Component_Score'))
BEGIN
	CREATE TABLE [dbo].[ScoreCard_User_Component_Score](
		[Global_Row_Id] [timestamp] NOT NULL,
		[ScoreCard_Id] [int] NOT NULL,
		[Component_Id] [int] NOT NULL,
		[Component_Type] [int] NOT NULL,
		[User_ID] [int] NOT NULL,
		[Score] [decimal](18, 2) NULL,
		[Updated_On] [datetime] NOT NULL,
		[Pass_Result] [nvarchar](100) NULL,
	 CONSTRAINT [PK_ScoreCard_User_Component_Score] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[Scorecard_User_Score]    Script Date: 9/9/2022 11:39:08 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('ScoreCard_User_Score'))
BEGIN
	CREATE TABLE [dbo].[Scorecard_User_Score](
		[Scorecard_Id] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Score] [decimal](18, 2) NULL,
		[Is_Final] [bit] NOT NULL,
		[Pass_Result] [nvarchar](20) NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Scorecard_User_Score] PRIMARY KEY CLUSTERED 
	(
		[Scorecard_Id] ASC,
		[User_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[Custom_Components]    Script Date: 10/11/2022 12:43:08 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME in ('Custom_Components'))
BEGIN
	CREATE TABLE [dbo].[Custom_Components](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Custom_Component_Id] [int] NOT NULL,
	[Custom_Component_Name] [nvarchar](max) NULL,
	[Meta_Data] [nvarchar](max) NULL,
	CONSTRAINT [PK_Custom_Components] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

IF NOT EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND
				 TABLE_NAME in ('Scorecards','ScoreCard_Components','ScoreCard_Container_Component','ScoreCard_Custom_Component_User_Scores','Scorecard_Templates','ScoreCard_User_Component_Score','ScoreCard_User_Score'))
BEGIN 
	ALTER TABLE [dbo].[ScoreCards] ADD  CONSTRAINT [DF_ScoreCards_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	ALTER TABLE [dbo].[ScoreCard_Components] ADD  CONSTRAINT [DF_ScoreCard_Components_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	ALTER TABLE [dbo].[ScoreCard_Components] ADD  CONSTRAINT [DF_ScoreCard_Components_Component_Name]  DEFAULT ('') FOR [Component_Name]
	ALTER TABLE [dbo].[ScoreCard_Components] ADD  CONSTRAINT [DF_ScoreCard_Components_Component_MetaData]  DEFAULT ('') FOR [Component_MetaData]
	ALTER TABLE [dbo].[ScoreCard_Components] ADD  CONSTRAINT [DF_ScoreCard_Components_Max_Points]  DEFAULT ((0.0)) FOR [Max_Points]
	ALTER TABLE [dbo].[ScoreCard_Components] ADD  CONSTRAINT [DF_ScoreCard_Components_Parent_Component_Id]  DEFAULT ((0)) FOR [Parent_Component_Id]
	ALTER TABLE [dbo].[ScoreCard_Container_Component] ADD  CONSTRAINT [DF_ScoreCard_Custom_Component_Definitions_Custom_Component_MetaData]  DEFAULT ('') FOR [Container_Component_MetaData]
	ALTER TABLE [dbo].[ScoreCard_Container_Component] ADD  CONSTRAINT [DF_ScoreCard_Custom_Component_Definitions_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores] ADD  CONSTRAINT [DF_ScoreCard_Custom_Component_User_Scores_Score_Metadata]  DEFAULT ('') FOR [Score_Metadata]
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores] ADD  CONSTRAINT [DF_ScoreCard_Custom_Component_User_Scores_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	ALTER TABLE [dbo].[Scorecard_User_Score] ADD  CONSTRAINT [DF_Scorecard_Users_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	ALTER TABLE [dbo].[ScoreCard_Components]  WITH CHECK ADD  CONSTRAINT [FK_ScoreCard_Components_ScoreCards] FOREIGN KEY([ScoreCard_Id])
	REFERENCES [dbo].[ScoreCards] ([ScoreCard_Id])
	ALTER TABLE [dbo].[ScoreCard_Components] CHECK CONSTRAINT [FK_ScoreCard_Components_ScoreCards]
	ALTER TABLE [dbo].[ScoreCard_Container_Component]  WITH CHECK ADD  CONSTRAINT [FK_ScoreCard_Custom_Component_Definitions_ScoreCards] FOREIGN KEY([ScoreCard_Id])
	REFERENCES [dbo].[ScoreCards] ([ScoreCard_Id])
	ALTER TABLE [dbo].[ScoreCard_Container_Component] CHECK CONSTRAINT [FK_ScoreCard_Custom_Component_Definitions_ScoreCards]
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores]  WITH CHECK ADD  CONSTRAINT [FK_ScoreCard_Custom_Component_User_Scores_ScoreCards] FOREIGN KEY([ScoreCard_Id])
	REFERENCES [dbo].[ScoreCards] ([ScoreCard_Id])
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores] CHECK CONSTRAINT [FK_ScoreCard_Custom_Component_User_Scores_ScoreCards]
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores]  WITH CHECK ADD  CONSTRAINT [FK_ScoreCard_Custom_Component_User_Scores_Users] FOREIGN KEY([User_Id])
	REFERENCES [dbo].[Users] ([User_Id])
	ALTER TABLE [dbo].[ScoreCard_Custom_Component_User_Scores] CHECK CONSTRAINT [FK_ScoreCard_Custom_Component_User_Scores_Users]
	ALTER TABLE [dbo].[ScoreCard_User_Component_Score]  WITH CHECK ADD  CONSTRAINT [FK_ScoreCard_User_Component_Score_ScoreCard_User_Component_Score] FOREIGN KEY([ScoreCard_Id])
	REFERENCES [dbo].[ScoreCards] ([ScoreCard_Id])
	ALTER TABLE [dbo].[ScoreCard_User_Component_Score] CHECK CONSTRAINT [FK_ScoreCard_User_Component_Score_ScoreCard_User_Component_Score]
	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'This will the Scorecard_ID from Scorecard table' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Scorecard_User_Score', @level2type=N'COLUMN',@level2name=N'Scorecard_Id'
END
GO
