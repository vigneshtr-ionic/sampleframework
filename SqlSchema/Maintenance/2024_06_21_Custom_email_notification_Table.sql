GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[Custom_Email_Notification]') AND type in (N'U'))
BEGIN
    CREATE TABLE Custom_Email_Notification (
        Id UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
        Module_Id INT NOT NULL UNIQUE FOREIGN KEY REFERENCES Modules(Module_ID),
        Created_On DATETIME DEFAULT (GETUTCDATE()),
        Recipient NVARCHAR(500),
        Subject NVARCHAR(650),
        Body NVARCHAR(MAX),
        Trigger_Frequency NVARCHAR(1000),
        Language NVARCHAR(10),
        Is_Enabled BIT,
        Updated_On DATETIME DEFAULT (GETUTCDATE()),
        Created_By INT FOREIGN KEY REFERENCES Users(User_Id),
        Meta_data NVARCHAR(1000)
    );
END;
GO