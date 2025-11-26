IF COL_LENGTH('Module_Audiences', 'Module_Rating') IS NULL
    BEGIN
        ALTER TABLE [dbo].Module_Audiences
            ADD Module_Rating INT NULL
    END
GO
IF COL_LENGTH('Module_Audiences_Deleted', 'Module_Rating') IS NULL
    BEGIN
        ALTER TABLE [dbo].Module_Audiences_Deleted
            ADD Module_Rating INT NULL
    END
GO
IF COL_LENGTH('Module_Audiences_Copy', 'Module_Rating') IS NULL
    BEGIN
        ALTER TABLE [dbo].Module_Audiences_Copy
            ADD Module_Rating INT NULL
    END
GO
IF COL_LENGTH('Module_Audiences_Archive', 'Module_Rating') IS NULL
    BEGIN
        ALTER TABLE [dbo].Module_Audiences_Archive
            ADD Module_Rating INT NULL
    END
GO