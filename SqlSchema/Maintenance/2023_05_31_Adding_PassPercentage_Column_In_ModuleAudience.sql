IF COL_LENGTH('Module_Audiences', 'Pass_Percentage') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Module_Audiences]
            ADD Pass_Percentage float NULL
    END
GO

IF COL_LENGTH('Module_Audiences_DELETED', 'Pass_Percentage') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Module_Audiences_DELETED]
            ADD Pass_Percentage float NULL
    END
GO

IF COL_LENGTH('Module_Audiences_Archive', 'Pass_Percentage') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Module_Audiences_Archive]
            ADD Pass_Percentage float NULL
    END
GO

IF COL_LENGTH('Module_Audiences_Copy', 'Pass_Percentage') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Module_Audiences_Copy]
            ADD Pass_Percentage float NULL
    END
GO

