IF COL_LENGTH('Quiz_Participants', 'Meta_Data') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants]
            ADD Meta_Data NVARCHAR(MAX) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Deleted', 'Meta_Data') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Deleted]
            ADD Meta_Data NVARCHAR(MAX) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Archive', 'Meta_Data') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Archive]
            ADD Meta_Data NVARCHAR(MAX) NULL
    END
GO
