IF OBJECT_ID ('Coaching_Reasons', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Coaching_Reasons](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Coaching_Reason_Id] [int] IDENTITY(1,1) NOT NULL,
		[Coaching_Reason_Value] [nvarchar](200) NOT NULL,
	 CONSTRAINT [PK_Coaching_Reasons] PRIMARY KEY CLUSTERED 
	(
		[Coaching_Reason_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]
END
GO

IF OBJECT_ID ('Coaching_Sessions', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Coaching_Sessions](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Coaching_Id] [int] IDENTITY(1,1) NOT NULL,
		[Coach_User_Id] [int] NOT NULL,
		[Coachee_User_Id] [int] NOT NULL,
		[Coaching_Date] [datetime] NOT NULL,
		[Coaching_Reason_Id] [int] NOT NULL,
		[Coaching_Text_Feedback] [nvarchar](max) NOT NULL,
		[Is_Live] [bit] NOT NULL,
		[Reset_Module_Progress] [bit] NOT NULL,
		[Is_Published] [bit] NOT NULL,
		[Is_Coaching_Accepted] [bit] NOT NULL,
		[Coaching_Accepted_Date] [datetime] NULL,
		[Last_Updated] [datetime] NOT NULL,
	 CONSTRAINT [PK_Coaching_Sessions] PRIMARY KEY CLUSTERED 
	(
		[Coaching_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

ALTER TABLE [dbo].[Coaching_Sessions] ADD  CONSTRAINT [DF_Coaching_Sessions_Coaching_Reason_Id]  DEFAULT ((1)) FOR [Coaching_Reason_Id]
ALTER TABLE [dbo].[Coaching_Sessions] ADD  CONSTRAINT [DF_Coaching_Sessions_Is_Coaching_Accepted]  DEFAULT ((0)) FOR [Is_Coaching_Accepted]

ALTER TABLE [dbo].[Coaching_Sessions]  WITH CHECK ADD  CONSTRAINT [FK_Coaching_Sessions_Coaching_Reasons] FOREIGN KEY([Coaching_Reason_Id])
REFERENCES [dbo].[Coaching_Reasons] ([Coaching_Reason_Id])

ALTER TABLE [dbo].[Coaching_Sessions] CHECK CONSTRAINT [FK_Coaching_Sessions_Coaching_Reasons]

ALTER TABLE [dbo].[Coaching_Sessions]  WITH CHECK ADD  CONSTRAINT [FK_Coaching_Sessions_Coaching_Sessions] FOREIGN KEY([Coaching_Id])
REFERENCES [dbo].[Coaching_Sessions] ([Coaching_Id])

ALTER TABLE [dbo].[Coaching_Sessions] CHECK CONSTRAINT [FK_Coaching_Sessions_Coaching_Sessions]

ALTER TABLE [dbo].[Coaching_Sessions]  WITH CHECK ADD  CONSTRAINT [FK_Coaching_Sessions_Coaching_Sessions1] FOREIGN KEY([Coaching_Id])
REFERENCES [dbo].[Coaching_Sessions] ([Coaching_Id])

ALTER TABLE [dbo].[Coaching_Sessions] CHECK CONSTRAINT [FK_Coaching_Sessions_Coaching_Sessions1]

ALTER TABLE [dbo].[Coaching_Sessions]  WITH CHECK ADD  CONSTRAINT [FK_Coaching_Sessions_Users] FOREIGN KEY([Coach_User_Id])
REFERENCES [dbo].[Users] ([User_Id])

ALTER TABLE [dbo].[Coaching_Sessions] CHECK CONSTRAINT [FK_Coaching_Sessions_Users]

ALTER TABLE [dbo].[Coaching_Sessions]  WITH CHECK ADD  CONSTRAINT [FK_Coaching_Sessions_Users1] FOREIGN KEY([Coachee_User_Id])
REFERENCES [dbo].[Users] ([User_Id])

ALTER TABLE [dbo].[Coaching_Sessions] CHECK CONSTRAINT [FK_Coaching_Sessions_Users1]

END
GO

IF OBJECT_ID ('Coaching_Attachments', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Coaching_Attachments](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Coaching_Attachment_Id] [int] IDENTITY(1,1) NOT NULL,
		[Coaching_Id] [int] NOT NULL,
		[Attachment_Url] [nvarchar](max) NOT NULL,
	 CONSTRAINT [PK_Coaching_Attachments] PRIMARY KEY CLUSTERED 
	(
		[Coaching_Attachment_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]


ALTER TABLE [dbo].[Coaching_Attachments]  WITH CHECK ADD  CONSTRAINT [FK_Coaching_Attachments_Coaching_Sessions] FOREIGN KEY([Coaching_Id])
REFERENCES [dbo].[Coaching_Sessions] ([Coaching_Id])

ALTER TABLE [dbo].[Coaching_Attachments] CHECK CONSTRAINT [FK_Coaching_Attachments_Coaching_Sessions]

END
GO

IF OBJECT_ID ('Coaching_Module_Mapping', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Coaching_Module_Mapping](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Coaching_Module_Mapping_Id] [int] IDENTITY(1,1) NOT NULL,
		[Coaching_Id] [int] NOT NULL,
		[Module_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
	 CONSTRAINT [PK_Coaching_Module_Mapping] PRIMARY KEY CLUSTERED 
	(
		[Coaching_Module_Mapping_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]

ALTER TABLE [dbo].[Coaching_Module_Mapping]  WITH CHECK ADD  CONSTRAINT [FK_Coaching_Module_Mapping_Coaching_Sessions] FOREIGN KEY([Coaching_Id])
REFERENCES [dbo].[Coaching_Sessions] ([Coaching_Id])

ALTER TABLE [dbo].[Coaching_Module_Mapping] CHECK CONSTRAINT [FK_Coaching_Module_Mapping_Coaching_Sessions]

ALTER TABLE [dbo].[Coaching_Module_Mapping]  WITH CHECK ADD  CONSTRAINT [FK_Coaching_Module_Mapping_Modules] FOREIGN KEY([Module_Id])
REFERENCES [dbo].[Modules] ([Module_ID])

ALTER TABLE [dbo].[Coaching_Module_Mapping] CHECK CONSTRAINT [FK_Coaching_Module_Mapping_Modules]

ALTER TABLE [dbo].[Coaching_Module_Mapping]  WITH CHECK ADD  CONSTRAINT [FK_Coaching_Module_Mapping_Skills] FOREIGN KEY([Skill_Id])
REFERENCES [dbo].[Skills] ([Skill_ID])

ALTER TABLE [dbo].[Coaching_Module_Mapping] CHECK CONSTRAINT [FK_Coaching_Module_Mapping_Skills]
END
GO

IF OBJECT_ID ('Coaching_Skill_Mapping', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Coaching_Skill_Mapping](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Coaching_Skill_Mapping_Id] [int] IDENTITY(1,1) NOT NULL,
		[Coaching_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Coaching_Skill_Classification] [nvarchar](50) NOT NULL,
	 CONSTRAINT [PK_Coachig_Skill_Mapping] PRIMARY KEY CLUSTERED 
	(
		[Coaching_Skill_Mapping_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]

ALTER TABLE [dbo].[Coaching_Skill_Mapping]  WITH CHECK ADD  CONSTRAINT [FK_Coachig_Skill_Mapping_Skills] FOREIGN KEY([Skill_Id])
REFERENCES [dbo].[Skills] ([Skill_ID])

ALTER TABLE [dbo].[Coaching_Skill_Mapping] CHECK CONSTRAINT [FK_Coachig_Skill_Mapping_Skills]

END
GO


IF OBJECT_ID ('Metrics_Master', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Metrics_Master](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Metric_Id] [int] IDENTITY(1,1) NOT NULL,
		[Metric_Name] [nvarchar](250) NOT NULL,
		[Metric_Key] [nvarchar](50) NOT NULL,
		[Metric_Unit] [nvarchar](50) NOT NULL,
		[Metric_Periodicity] [nvarchar](50) NOT NULL,
		[CreatedOn] [datetime] NOT NULL,
		[UpdatedOn] [datetime] NOT NULL,
	 CONSTRAINT [PK_Metrics_Master] PRIMARY KEY CLUSTERED 
	(
		[Metric_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]

ALTER TABLE [dbo].[Metrics_Master]  WITH CHECK ADD  CONSTRAINT [FK_Metrics_Master_Metrics_Master] FOREIGN KEY([Metric_Id])
REFERENCES [dbo].[Metrics_Master] ([Metric_Id])

ALTER TABLE [dbo].[Metrics_Master] CHECK CONSTRAINT [FK_Metrics_Master_Metrics_Master]
END
GO


IF OBJECT_ID ('Metrics_TimeStamps', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Metrics_TimeStamps](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Metric_Timestamp_Id] [int] IDENTITY(1,1) NOT NULL,
		[Metric_TimeStamp_Display] [nvarchar](50) NOT NULL,
		[Metric_TimeStamp] [nvarchar](50) NOT NULL,
		[Metric_Date] [datetime] NOT NULL,
		[CreatedOn] [datetime] NOT NULL,
		[UpdatedOn] [datetime] NOT NULL,
	 CONSTRAINT [PK_Metrics_TimeStamps] PRIMARY KEY CLUSTERED 
	(
		[Metric_Timestamp_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]
END
GO

IF OBJECT_ID ('Metrics_Summary', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Metrics_Summary](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Metric_Summary_Id] [int] IDENTITY(1,1) NOT NULL,
		[Metric_TimeStamp_Id] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Metric_Score] [decimal](18, 2) NOT NULL,
		[Metric_Target] [decimal](18, 2) NOT NULL,
		[Is_Action_Taken] [bit] NOT NULL,
		[Action_Type] [int] NOT NULL,
		[Action_Record_Id] [int] NOT NULL,
		[CreatedOn] [datetime] NOT NULL,
		[UpdatedOn] [datetime] NOT NULL,
	 CONSTRAINT [PK_Metrics_Summary] PRIMARY KEY CLUSTERED 
	(
		[Metric_Summary_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]

ALTER TABLE [dbo].[Metrics_Summary] ADD  CONSTRAINT [DF_Metrics_Summary_Is_Action_Taken]  DEFAULT ((0)) FOR [Is_Action_Taken]
ALTER TABLE [dbo].[Metrics_Summary] ADD  CONSTRAINT [DF_Metrics_Summary_Action_Type]  DEFAULT ((0)) FOR [Action_Type]
ALTER TABLE [dbo].[Metrics_Summary] ADD  CONSTRAINT [DF_Metrics_Summary_Action_Record_Id]  DEFAULT ((0)) FOR [Action_Record_Id]

ALTER TABLE [dbo].[Metrics_Summary]  WITH CHECK ADD  CONSTRAINT [FK_Metrics_Summary_Metrics_TimeStamps] FOREIGN KEY([Metric_TimeStamp_Id])
REFERENCES [dbo].[Metrics_TimeStamps] ([Metric_Timestamp_Id])

ALTER TABLE [dbo].[Metrics_Summary] CHECK CONSTRAINT [FK_Metrics_Summary_Metrics_TimeStamps]

END
GO

IF OBJECT_ID ('Metrics_Value', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Metrics_Value](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Metric_Record_Id] [int] IDENTITY(1,1) NOT NULL,
		[Metric_Timestamp_Id] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Metric_Id] [int] NOT NULL,
		[Metric_Value] [decimal](18, 0) NOT NULL,
		[Metric_Target] [decimal](18, 0) NOT NULL,
		[CreatedOn] [datetime] NOT NULL,
		[UpdattedOn] [datetime] NOT NULL,
	 CONSTRAINT [PK_Metrics_Value] PRIMARY KEY CLUSTERED 
	(
		[Metric_Record_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]

ALTER TABLE [dbo].[Metrics_Value] CHECK CONSTRAINT [FK_Metrics_Value_Metrics_Master]

ALTER TABLE [dbo].[Metrics_Value]  WITH CHECK ADD  CONSTRAINT [FK_Metrics_Value_Metrics_TimeStamps] FOREIGN KEY([Metric_Timestamp_Id])
REFERENCES [dbo].[Metrics_TimeStamps] ([Metric_Timestamp_Id])

ALTER TABLE [dbo].[Metrics_Value] CHECK CONSTRAINT [FK_Metrics_Value_Metrics_TimeStamps]

ALTER TABLE [dbo].[Metrics_Value]  WITH CHECK ADD  CONSTRAINT [FK_Metrics_Value_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])

ALTER TABLE [dbo].[Metrics_Value] CHECK CONSTRAINT [FK_Metrics_Value_Users]

END
GO


IF NOT EXISTS(Select 1 from Coaching_Reasons)
BEGIN
SET IDENTITY_INSERT [dbo].[Coaching_Reasons] ON 

INSERT [dbo].[Coaching_Reasons] ([Coaching_Reason_Id], [Coaching_Reason_Value]) VALUES (1, N'Coaching Reason 1')

INSERT [dbo].[Coaching_Reasons] ([Coaching_Reason_Id], [Coaching_Reason_Value]) VALUES (2, N'Coaching Reason 2')

SET IDENTITY_INSERT [dbo].[Coaching_Reasons] OFF
END
GO