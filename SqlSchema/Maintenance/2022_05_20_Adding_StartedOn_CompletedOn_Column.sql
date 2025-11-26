IF COL_LENGTH('Journey_User_Summary', 'Started_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_User_Summary]
            ADD Started_On datetime NULL
    END
GO
IF COL_LENGTH('Journey_User_Summary', 'Completed_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_User_Summary]
            ADD Completed_On datetime NULL
    END
GO
