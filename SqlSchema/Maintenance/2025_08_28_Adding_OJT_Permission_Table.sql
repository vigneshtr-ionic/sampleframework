IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'OJT_Permissions' AND schema_id = SCHEMA_ID('dbo'))
BEGIN
    CREATE TABLE OJT_Permissions (
        Permission_Id INT IDENTITY(1,1) PRIMARY KEY,
        OJT_Id INT NOT NULL,
        User_Id INT NOT NULL,
        Permissions_Bitwise TINYINT DEFAULT 1,
        Created_By INT NOT NULL,
        Created_On DATETIME DEFAULT GETUTCDATE(),
        Updated_On DATETIME DEFAULT GETUTCDATE(),
        
        CONSTRAINT FK_OJT_Permissions_OJT 
            FOREIGN KEY (OJT_Id) REFERENCES OJT(OJT_Id) ON DELETE CASCADE,
        CONSTRAINT FK_OJT_Permissions_User 
            FOREIGN KEY (User_Id) REFERENCES Users(User_Id),
        CONSTRAINT FK_OJT_Permissions_Creator 
            FOREIGN KEY (Created_By) REFERENCES Users(User_Id),
        
        CONSTRAINT UQ_OJT_User UNIQUE (OJT_Id, User_Id)
    );
    
    PRINT 'OJT_Permissions table created successfully';
END
ELSE
BEGIN
    PRINT 'OJT_Permissions table already exists - skipped';
END

IF NOT EXISTS (SELECT 1 FROM sys.columns 
               WHERE object_id = OBJECT_ID('OJT') 
               AND name = 'Allow_Other_Trainers')
BEGIN
    ALTER TABLE OJT 
    ADD Allow_Other_Trainers BIT NOT NULL DEFAULT 0;
    
    PRINT 'Allow_Other_Trainers column added successfully';
END
ELSE
BEGIN
    PRINT 'Allow_Other_Trainers column already exists - skipped';
END

GO


