IF OBJECT_ID('OJT', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT](
		[Global_Row_Id] [timestamp] NOT NULL,
		[OJT_Id] [int] IDENTITY(1,1) NOT NULL,
		[OJT_Name] [nvarchar](1000) NOT NULL,
		[OJT_Description] [nvarchar](max) NOT NULL,
		[Status] [int] NOT NULL,
		[Image_Url] [nvarchar](max) NOT NULL,
		[Venue] [nvarchar](max) NOT NULL,
		[Location_Meta_Data] [nvarchar](max) NOT NULL,
		[Objectives] [nvarchar](max) NOT NULL,
		[PassSetting_Meta_Data] [nvarchar](max) NOT NULL,
		[Due_Days] [int]  NULL,
		[IsOpenToPeers] [bit]  NULL,
		[OJT_Meta_Data] [nvarchar](max)  NULL,
		[Created_by] [int] NOT NULL,
		[Created_on] [datetime] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_OJT] PRIMARY KEY CLUSTERED 
	(
		[OJT_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

END
GO


IF OBJECT_ID('OJT_Attempts', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_Attempts](
		[Global_Row_Id] [timestamp] NOT NULL,
		[OJT_ID] [int] NOT NULL,
		[Evaluatee_Id] [int] NOT NULL,
		[Attempt_Number] [int] NOT NULL,
		[Score] DECIMAL(18,2)  NULL,
		[Start_Date]  datetime  null,
		[End_Date]  datetime  null,
		[Updated_On] [datetime] NOT NULL
		)
	 
END
GO






IF OBJECT_ID('OJT_Skill_Mapping', 'U') IS NULL
BEGIN

	CREATE TABLE [dbo].[OJT_Skill_Mapping](
		[Global_Row_Id] [timestamp] NOT NULL,
		[OJT_Skill_Mapping_Id] [int] IDENTITY(1,1) NOT NULL,
		[OJT_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Updated_On] dateTime not null
	 CONSTRAINT [PK_OJT_Skill_Mapping] PRIMARY KEY CLUSTERED 
	(
		[OJT_Skill_Mapping_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]

END

GO




IF OBJECT_ID('Pass_codes', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Pass_codes](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Entity_Id] [int] NOT NULL,
		[Entity_Type] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Verifier_User_Id] [int] NULL,
		[Code] [int] NOT NULL,
		[Code_Type] [int] NOT NULL,
		[Validity] [int] NOT NULL,
		[Created_On] datetime not null,
		[Updated_On] datetime not null
 	 )
END
GO
IF OBJECT_ID('OJT_Pointers', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_Pointers](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Question_Id] [int] NOT NULL,
		[Rule_Id] [int] Identity(1,1) NOT NULL,
		[Rule_Type] [int] NOT NULL,
		[Rule_Input] nvarchar(max)  NULL,
		[OJT_Pointer] nvarchar(max)  NULL,
		[Updated_On] datetime not null,
		 CONSTRAINT [PK_OJTPointers] PRIMARY KEY CLUSTERED 
	(
		[Rule_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]
 	 
END
GO


IF OBJECT_ID('OJT_Audience_Summary', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_Audience_Summary](
		[Global_Row_Id] [timestamp] NOT NULL,
		[OJT_Id] [int] NOT NULL,
		[Evaluation_Id] [int]  NOT NULL,
		[Audience_User_Id] [int] NOT NULL,
		[Meta_Data] nvarchar(max)  NULL,
		[Review_Text] nvarchar(max)  NULL,
		[ReAttempt_Count] [int]  NULL,
		[Completion_Progress] int Null,
		[Start_Date]  datetime  null,
		[End_Date]  datetime  null,
		[Updated_On] datetime not null,
		[IsEnrolled] bit NOT NULL
		)
END
GO

IF OBJECT_ID('OJT_Durations', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_Durations](
		[Global_Row_Id] [timestamp] NOT NULL,
		[OJT_Id] [int] NOT NULL,
		[Evaluator_Id] [int]  NOT NULL,
		[Evaluatee_Id] [int] NOT NULL,
		[Action_Type]  [int]  NOT NULL,
		[Action_Group] nvarchar(1000) NOT  NULL,
		[Updated_On] datetime not null
		)
END
GO




IF COL_LENGTH('OJT', 'OJT_Duration') IS NULL
BEGIN
    ALTER TABLE OJT
    ADD OJT_Duration varchar(100)
END

GO


IF COL_LENGTH('OJT_Audience_Summary', 'TimeSpent_Minutes') IS NULL
BEGIN
    ALTER TABLE OJT_Audience_Summary
    ADD TimeSpent_Minutes int
END


IF COL_LENGTH('OJT_Audience_Summary', 'OJT_Engagement') IS NULL
BEGIN
    ALTER TABLE OJT_Audience_Summary
    ADD OJT_Engagement int
END




IF COL_LENGTH('OJT_Audience_Summary', 'Score') IS NULL
BEGIN
    ALTER TABLE OJT_Audience_Summary
    ADD Score DECIMAL(18,2) NULL

END



IF COL_LENGTH('OJT_Audience_Summary', 'Pass_Criteria_Result') IS NULL
BEGIN
    ALTER TABLE OJT_Audience_Summary
    ADD Pass_Criteria_Result bit NULL

END

IF COL_LENGTH('OJT_Audience_Summary', 'Pass_Percentage') IS NULL
BEGIN
    ALTER TABLE OJT_Audience_Summary
    ADD Pass_Percentage decimal NULL

END

GO


--------------INDEX-------------

IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'NCI_Evaluation_Audiences_Evaluation_Status' AND object_id = OBJECT_ID('Evaluation_Audiences'))
    BEGIN
		CREATE NONCLUSTERED INDEX [NCI_Evaluation_Audiences_Evaluation_Status]
		ON [dbo].[Evaluation_Audiences] ([Evaluation_Status])
		INCLUDE ([Evaluation_Id],[Evaluatee_User_Id])
END
GO
IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'NclIndx_Evaluation_Id_Evaluation_Question_Id' AND object_id = OBJECT_ID('Evaluation_Responses'))
    BEGIN
		CREATE NONCLUSTERED INDEX [NclIndx_Evaluation_Id_Evaluation_Question_Id]
		ON [dbo].[Evaluation_Responses] ([Evaluation_Id],[Evaluation_Question_Id])
END
GO



IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'NCLIndex_Evaluation_Audiences_Evaluation_Id' AND object_id = OBJECT_ID('Evaluation_Audiences'))
   BEGIN
		CREATE NONCLUSTERED INDEX [NCLIndex_Evaluation_Audiences_Evaluation_Id]
		ON [dbo].[Evaluation_Audiences] ([Evaluation_Id])
		INCLUDE ([Evaluator_User_Id],[Evaluatee_User_Id],[Evaluation_Status],[Updated_On])
	END
GO


IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'NCLIndx_User_Managers_Manager_Id' AND object_id = OBJECT_ID('User_Managers'))
   BEGIN
	CREATE NONCLUSTERED INDEX [NCLIndx_User_Managers_Manager_Id]
	ON [dbo].[User_Managers] ([Manager_Id])
	INCLUDE ([User_Id])
	END
GO


GO
IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'NCLIndx_User_Managers_Manager_Type_Id' AND object_id = OBJECT_ID('User_Managers'))
   BEGIN
	CREATE NONCLUSTERED INDEX [NCLIndx_User_Managers_Manager_Type_Id]
	ON [dbo].[User_Managers] ([User_Id])
	INCLUDE ([Manager_Type_Id])
	END
GO



