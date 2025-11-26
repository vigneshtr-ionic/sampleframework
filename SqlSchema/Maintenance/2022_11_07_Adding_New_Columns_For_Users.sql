IF COL_LENGTH('Users', 'Created_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users]
            ADD Created_By INT NULL
    END
GO
IF COL_LENGTH('Users', 'Creation_Source') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users]
            ADD Creation_Source INT NULL
    END
GO
IF COL_LENGTH('Users_Deleted', 'Created_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users_Deleted]
            ADD Created_By INT NULL
    END
GO
IF COL_LENGTH('Users_Deleted', 'Creation_Source') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users_Deleted]
            ADD Creation_Source INT NULL
    END
GO