GO
IF NOT EXISTS (SELECT * FROM sysobjects WHERE name='E_Signatures' AND xtype='U')
BEGIN
    CREATE TABLE [dbo].[E_Signatures] (
        [ID] UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
        [Action_Name] NVARCHAR(150) NOT NULL,
        [Description] NVARCHAR(500) NULL,
        [Message] NVARCHAR(max) NOT NULL,
        [Configuration] NVARCHAR(500) NOT NULL,
        [Created_By] INT NOT NULL FOREIGN KEY REFERENCES Users(User_Id),
        [Created_On] DATETIME NOT NULL DEFAULT GETUTCDATE(),
        [Updated_On] DATETIME NULL
    );
END;
GO

IF NOT EXISTS (SELECT * FROM sysobjects WHERE name='E_Signature_Entity_Mappings' AND xtype='U')
BEGIN
    CREATE TABLE [dbo].[E_Signature_Entity_Mappings] (
        [ID] UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
        [Signature_Id] UNIQUEIDENTIFIER NOT NULL FOREIGN KEY REFERENCES E_Signatures(ID),  
        [Entity_Id] INT NOT NULL,     
        [Entity_Type] INT NOT NULL,
        [Created_By] INT NOT NULL FOREIGN KEY REFERENCES Users(User_Id),               
        [Created_On] DATETIME NOT NULL DEFAULT GETUTCDATE(),
    );
END;
GO

IF NOT EXISTS (SELECT * FROM sysobjects WHERE name='E_Signature_Audit_Logs' AND xtype='U')
BEGIN
CREATE TABLE E_Signature_Audit_Logs (
    ID UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(), 
    Signature_Id UNIQUEIDENTIFIER NOT NULL FOREIGN KEY REFERENCES E_Signatures(ID), 
	E_Signature_Mapping_Id UNIQUEIDENTIFIER NOT NULL FOREIGN KEY REFERENCES E_Signature_Entity_Mappings(ID),
    Learner_Id INT NOT NULL FOREIGN KEY REFERENCES Users(User_Id),         
    Learner_TimeStamp DATETIME,       
    Created_On DATETIME DEFAULT GETUTCDATE(),  
    Updated_On DATETIME, 
);
END;
GO


---Increase the performance in fetching list of templates 
CREATE NONCLUSTERED INDEX IX_E_Signatures_CreatedOn_By
ON E_Signatures (Created_On DESC, Created_By);

GO