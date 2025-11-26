IF COL_LENGTH('Learner_Journeys', 'Journey_Type') IS NULL
BEGIN
	ALTER TABLE dbo.Learner_Journeys 
	ADD Journey_Type int NOT NULL 
	CONSTRAINT DF_Learner_Journeys_Journey_Type DEFAULT 1

	DECLARE @v sql_variant 
	SET @v = N'1 - Regular one-size-fits-all Journey; 2 - Personalized AI-driven adaptive journey'
	EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'Learner_Journeys', N'COLUMN', N'Journey_Type';

	ALTER TABLE dbo.Learner_Journeys 
	ADD Default_Skill_Mapping_Id int NULL
END
GO

IF COL_LENGTH('Learner_Journeys_DELETED', 'Journey_Type') IS NULL
BEGIN
	ALTER TABLE dbo.Learner_Journeys_DELETED 
	ADD Journey_Type int NOT NULL 
	CONSTRAINT DF_Learner_Journeys_DELETED_Journey_Type DEFAULT ((1))

	DECLARE @v sql_variant 
	SET @v = N'1 - Regular one-size-fits-all Journey; 2 - Personalized AI-driven adaptive journey'
	EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'Learner_Journeys_DELETED', N'COLUMN', N'Journey_Type'

	ALTER TABLE dbo.Learner_Journeys_DELETED 
	ADD Default_Skill_Mapping_Id int NULL
END
GO

IF COL_LENGTH('Journey_Users', 'Launched_Date') IS NULL
BEGIN
	ALTER TABLE dbo.Journey_Users 
	ADD Launched_Date datetime NULL
	CONSTRAINT DF_Journey_Users_Launched_Date DEFAULT (getutcdate())
END

IF COL_LENGTH('Journey_Users_DELETED', 'Launched_Date') IS NULL
BEGIN
	ALTER TABLE dbo.Journey_Users_DELETED 
	ADD Launched_Date datetime NULL
	CONSTRAINT DF_Journey_Users_DELETED_Launched_Date DEFAULT (getutcdate()) 
END

-- Journey_Skills_Plan table script
IF OBJECT_ID ('Journey_Skills_Plan', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Journey_Skills_Plan](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Journey_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Recommended_Learning_Hours] [decimal](18, 2) NOT NULL,
		[Meta_Data] [nvarchar](4000) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Journey_Skills_Plan] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[Journey_Skills_Plan] 
	ADD  CONSTRAINT [DF_Journey_Skills_Plan_Meta_Data]  
	DEFAULT ('') FOR [Meta_Data]

	ALTER TABLE [dbo].[Journey_Skills_Plan] 
	ADD  CONSTRAINT [DF_Journey_Skills_Plan_Updated_On]  
	DEFAULT (getutcdate()) FOR [Updated_On]
END
GO

-- Journey_Mandatory_Learning
IF OBJECT_ID ('Journey_Mandatory_Learning', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Journey_Mandatory_Learning](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Journey_Id] [int] NOT NULL,
		[Learning_Item_Type] [int] NOT NULL,
		[Learning_Item_Id] [int] NOT NULL,
		[Meta_Data] [nvarchar](4000) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Journey_Mandatory_Learning] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]
	
	ALTER TABLE [dbo].[Journey_Mandatory_Learning] 
	ADD  CONSTRAINT [DF_Journey_Mandatory_Learning_Meta_Data]  
	DEFAULT ('') FOR [Meta_Data]
	
	ALTER TABLE [dbo].[Journey_Mandatory_Learning] 
	ADD  CONSTRAINT [DF_Journey_Mandatory_Learning_Updated_On]  
	DEFAULT (getutcdate()) FOR [Updated_On]

	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'1- Module, 2-Artefact, 3-Coaching' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Journey_Mandatory_Learning', @level2type=N'COLUMN',@level2name=N'Learning_Item_Type'
END
GO

IF OBJECT_ID ('User_Module_Day_Wise_Learning_History', 'U') IS NULL
BEGIN	
	CREATE TABLE [dbo].[User_Module_Day_Wise_Learning_History](
		[Global_Row_Id] [timestamp] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Module_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Learning_Date] [date] NOT NULL,
		[Time_Spent] [decimal](18, 0) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_User_Module_Day_Wise_Learning_History] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	CREATE TABLE [dbo].[User_Module_Day_Wise_Learning_History_Deleted](
		[Global_Row_Id] [timestamp] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Module_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Learning_Date] [date] NOT NULL,
		[Time_Spent] [decimal](18, 0) NOT NULL,
		[Updated_On] [datetime] NOT NULL
	) ON [PRIMARY]
END
GO

IF OBJECT_ID ('Journey_Skill_Enrollments', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Journey_Skill_Enrollments](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Journey_Id] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Initial_Skill_Score] [decimal](18, 0) NOT NULL,
		[Learning_Hours_Completed] [decimal](18, 2) NOT NULL,
		[Target_Learning_Hours] [decimal](18, 2) NOT NULL,
		[Percentage_Completion] [decimal](18, 2) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Journey_Skill_Enrollments] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[Journey_Skill_Enrollments] 
		ADD  CONSTRAINT [DF_Table_1_Update_On]  
		DEFAULT (getutcdate()) FOR [Updated_On]
END
GO
