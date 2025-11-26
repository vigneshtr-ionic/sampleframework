IF (NOT EXISTS (SELECT * 
                 FROM INFORMATION_SCHEMA.TABLES 
                 WHERE TABLE_SCHEMA = 'dbo' 
                 AND  TABLE_NAME = 'User_Skill_Progress'))
BEGIN

		CREATE TABLE [dbo].[User_Skill_Progress] (
			[Id] [uniqueidentifier] NOT NULL,
			[Skill_Id] INT NOT NULL,
			[User_Id] INT NOT NULL,
			[Proficiency_Level] INT,
			[Completed_Learning_Minutes] INT,
			[Target_Learning_Minutes] INT,
			[Created_On] [datetime] NOT NULL,
			[Updated_On] [datetime] NOT NULL,
			[Version] [int] NULL
		) ON [PRIMARY] 	

		ALTER TABLE [dbo].[User_Skill_Progress] ADD  CONSTRAINT [PK_User_Skill_Progress] PRIMARY KEY CLUSTERED 
		(
			[Id] ASC
		)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
		
		ALTER TABLE [dbo].[User_Skill_Progress] ADD  CONSTRAINT [DF_User_Skill_Progress_Created_On]  DEFAULT (getutcdate()) FOR [Created_On]
		
		ALTER TABLE [dbo].[User_Skill_Progress] ADD  CONSTRAINT [DF_User_Skill_Progress_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
		
		ALTER TABLE [dbo].[User_Skill_Progress]  WITH CHECK ADD  CONSTRAINT [FK_User_Skill_Progress_Skills] FOREIGN KEY([Skill_ID])
		REFERENCES [dbo].[Skills] ([Skill_ID])
		
		ALTER TABLE [dbo].[User_Skill_Progress] CHECK CONSTRAINT [FK_User_Skill_Progress_Skills]
		
		ALTER TABLE [dbo].[User_Skill_Progress]  WITH CHECK ADD  CONSTRAINT [FK_User_Skill_Progress_Users] FOREIGN KEY([User_Id])
		REFERENCES [dbo].[Users] ([User_Id])
		
		ALTER TABLE [dbo].[User_Skill_Progress] CHECK CONSTRAINT [FK_User_Skill_Progress_Users]

		ALTER TABLE [dbo].[User_Skill_Progress] ADD CONSTRAINT [UC_Skill_User_Proficiency] UNIQUE ([Skill_Id],[User_Id],[Proficiency_Level]);

END