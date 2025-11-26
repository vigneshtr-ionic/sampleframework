IF COL_LENGTH('Journey_User_Summary', 'Learning_Items_Started') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_User_Summary]
            ADD Learning_Items_Started INT NULL
    END
GO