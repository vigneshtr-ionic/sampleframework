IF COL_LENGTH('Users', 'Profile_Headline') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users]
            ADD Profile_Headline NVARCHAR(50) NULL
    END
GO
IF COL_LENGTH('Users', 'Profile_Description') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users]
            ADD Profile_Description NVARCHAR(350) NULL
    END
GO
IF COL_LENGTH('Users_Deleted', 'Profile_Headline') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users_Deleted]
            ADD Profile_Headline NVARCHAR(50) NULL
    END
GO
IF COL_LENGTH('Users_Deleted', 'Profile_Description') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users_Deleted]
            ADD Profile_Description NVARCHAR(350) NULL
    END
GO