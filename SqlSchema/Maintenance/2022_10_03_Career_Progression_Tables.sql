IF NOT EXISTS (
    SELECT *
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_NAME = N'Organisation_Roles'
)
BEGIN
    CREATE TABLE [dbo].[Organisation_Roles]
    (
        [Id] UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
        [Name] NVARCHAR(200) NOT NULL,
        [Designation_List_Item_Id] INT NOT NULL,
        [Department_List_Item_Id] INT NOT NULL,
        [Leadership_List_Item_Id] INT NOT NULL,
        [User_Defined_Fields_Skills_Mapping_Id] INT NOT NULL,
        [Meta_Data] NVARCHAR(max)
    );
END
GO


IF NOT EXISTS (
    SELECT *
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_NAME = N'Organisation_Role_Mappings'
)
BEGIN
    CREATE TABLE [dbo].[Organisation_Role_Mappings]
    (
        [Id] UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
        [Source_Role_Id] UNIQUEIDENTIFIER,
        [Target_Role_Id] UNIQUEIDENTIFIER,
        [Bidirectional] BIT,
        [Movement_Type] INT NOT NULL,
        CONSTRAINT FK_Organisation_Roles_Source_Role_Id FOREIGN KEY (Source_Role_Id)
        REFERENCES Organisation_Roles(Id),
        CONSTRAINT FK_Organisation_Roles_Target_Role_Id FOREIGN KEY (Target_Role_Id)
        REFERENCES Organisation_Roles(Id)
    );
END
GO


IF EXISTS (
    SELECT 1 
    FROM SYS.EXTENDED_PROPERTIES 
    WHERE [major_id] = OBJECT_ID('Organisation_Role_Mappings') 
    AND [name] = N'MS_Description' 
    AND minor_id = (SELECT column_id FROM sys.all_columns WHERE object_id = OBJECT_ID('Organisation_Role_Mappings') AND Name = 'Movement_Type')
)
BEGIN
    EXEC sys.sp_updateextendedproperty
    @name=N'MS_Description', 
    @value=N'1 - Lateral; 2 - Upward;' , 
    @level0type=N'SCHEMA',
    @level0name=N'dbo', 
    @level1type=N'TABLE',
    @level1name=N'Organisation_Role_Mappings',
    @level2type=N'COLUMN',
    @level2name=N'Movement_Type'
END
ELSE
BEGIN
    EXEC sys.sp_addextendedproperty
    @name=N'MS_Description', 
    @value=N'1 - Lateral; 2 - Upward;' , 
    @level0type=N'SCHEMA',
    @level0name=N'dbo', 
    @level1type=N'TABLE',
    @level1name=N'Organisation_Role_Mappings',
    @level2type=N'COLUMN',
    @level2name=N'Movement_Type'
END
GO


IF NOT EXISTS (
    SELECT *
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_NAME = N'User_Career_Progression'
)
BEGIN
    CREATE TABLE [dbo].[User_Career_Progression]
    (
        [Id] UNIQUEIDENTIFIER DEFAULT NEWID(),
        [Version] INT DEFAULT 1,
        [User_Id] INT NOT NULL,
        [From_Role_Id] UNIQUEIDENTIFIER,
        [To_Role_Id] UNIQUEIDENTIFIER,
        [Career_Aspiration_Role_Id] UNIQUEIDENTIFIER,
        [Learner_Comments] NVARCHAR(max),
        [Manager_Id] INT NOT NULL,
        [Manager_Comments] NVARCHAR(max),
        [Status] INT NOT NULL,
        [Progression_Snapshot] NVARCHAR(max),
        [Meta_Data] NVARCHAR(max) DEFAULT NULL,
        [Created_On] DATETIME DEFAULT GETUTCDATE(),
        [Updated_On] DATETIME,
        CONSTRAINT FK_Organisation_Roles_From_Role_Id FOREIGN KEY (From_Role_Id)
        REFERENCES Organisation_Roles(Id),
        CONSTRAINT FK_Organisation_Roles_To_Role_Id FOREIGN KEY (To_Role_Id)
        REFERENCES Organisation_Roles(Id)
    );
END
GO


IF EXISTS (
    SELECT 1 
    FROM SYS.EXTENDED_PROPERTIES 
    WHERE [major_id] = OBJECT_ID('User_Career_Progression') 
    AND [name] = N'MS_Description' 
    AND minor_id = (SELECT column_id FROM sys.all_columns WHERE object_id = OBJECT_ID('User_Career_Progression') AND Name = 'Status')
)
BEGIN
    EXEC sys.sp_updateextendedproperty
    @name=N'MS_Description', 
    @value=N'1 - Requested; 2 - Approved; 3 - Rejected; 4 - Completed;' , 
    @level0type=N'SCHEMA',
    @level0name=N'dbo', 
    @level1type=N'TABLE',
    @level1name=N'User_Career_Progression',
    @level2type=N'COLUMN',
    @level2name=N'Status'
END
ELSE
BEGIN
    EXEC sys.sp_addextendedproperty
    @name=N'MS_Description', 
    @value=N'1 - Requested; 2 - Approved; 3 - Rejected; 4 - Completed;' , 
    @level0type=N'SCHEMA',
    @level0name=N'dbo', 
    @level1type=N'TABLE',
    @level1name=N'User_Career_Progression',
    @level2type=N'COLUMN',
    @level2name=N'Status'
END
GO