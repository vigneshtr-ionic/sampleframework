IF NOT EXISTS (SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME = 'Module_Audience_MOOC_Metadata')
BEGIN
    CREATE TABLE [dbo].[Module_Audience_MOOC_Metadata] (
        [Id] INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        [Module_Id] INT NOT NULL,
        [User_Id] INT NOT NULL,
        [Attempts] INT NOT NULL,
        [RemainingAttempts] INT NOT NULL,
        [AssessmentResult] NVARCHAR(150) NULL,
		[ProctoringResult] NVARCHAR(150) NULL,
		[OverallResult] NVARCHAR(150) NULL,
        [Created_On] DATETIME NOT NULL CONSTRAINT DF_Module_Audience_MOOC_Metadata_Created_On DEFAULT (GETUTCDATE()),
		[Updated_On] DATETIME NOT NULL CONSTRAINT DF_Module_Audience_MOOC_Metadata_Updated_On DEFAULT (GETUTCDATE())
        CONSTRAINT [FK_Module_Audience_MOOC_Metadata_MOD_Modules] FOREIGN KEY ([Module_Id]) REFERENCES [dbo].[Modules]([Module_ID]),
        CONSTRAINT [FK_Module_Audience_MOOC_Metadata_Users] FOREIGN KEY ([User_Id]) REFERENCES [dbo].[Users]([User_Id])
    );
	 CREATE NONCLUSTERED INDEX IX_Module_Audience_MOOC_Metadata_Module_User
     ON [dbo].[Module_Audience_MOOC_Metadata] ([Module_Id], [User_Id]);
END