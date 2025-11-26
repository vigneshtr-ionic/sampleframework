IF COL_LENGTH('Quiz_Participants', 'Identity_Result_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants]
            ADD
                Identity_Result_Score decimal(18, 2) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants', 'Identity_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants]
            ADD
                Identity_Result nvarchar(50) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants', 'Identity_Updated_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants]
            ADD
                Identity_Updated_By int NULL
    END
GO

IF COL_LENGTH('Quiz_Participants', 'Identity_Updated_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants]
            ADD
                Identity_Updated_On datetime NULL
    END
GO

IF COL_LENGTH('Quiz_Participants', 'Modified_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants]
            ADD
                Modified_Result nvarchar(50) NULL
    END
GO

--Adding columns to Quiz_Participants_Deleted table

IF COL_LENGTH('Quiz_Participants_Deleted', 'Identity_Result_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Deleted]
            ADD
                Identity_Result_Score decimal(18, 2) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Deleted', 'Identity_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Deleted]
            ADD
                Identity_Result nvarchar(50) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Deleted', 'Identity_Updated_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Deleted]
            ADD
                Identity_Updated_By int NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Deleted', 'Identity_Updated_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Deleted]
            ADD
                Identity_Updated_On datetime NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Deleted', 'Modified_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Deleted]
            ADD
                Modified_Result nvarchar(50) NULL
    END
GO


--Adding columns to Quiz_Participants_Past_Attempts table

IF COL_LENGTH('Quiz_Participants_Past_Attempts', 'Identity_Result_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts]
            ADD
                Identity_Result_Score decimal(18, 2) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts', 'Identity_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts]
            ADD
                Identity_Result nvarchar(50) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts', 'Identity_Updated_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts]
            ADD
                Identity_Updated_By int NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts', 'Identity_Updated_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts]
            ADD
                Identity_Updated_On datetime NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts', 'Modified_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts]
            ADD
                Modified_Result nvarchar(50) NULL
    END
GO


--Adding columns to Quiz_Participants_Past_Attempts_DELETED table

IF COL_LENGTH('Quiz_Participants_Past_Attempts_DELETED', 'Identity_Result_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_DELETED]
            ADD
                Identity_Result_Score decimal(18, 2) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_DELETED', 'Identity_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_DELETED]
            ADD
                Identity_Result nvarchar(50) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_DELETED', 'Identity_Updated_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_DELETED]
            ADD
                Identity_Updated_By int NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_DELETED', 'Identity_Updated_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_DELETED]
            ADD
                Identity_Updated_On datetime NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_DELETED', 'Modified_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_DELETED]
            ADD
                Modified_Result nvarchar(50) NULL
    END
GO

--Adding columns to Quiz_Participants_Past_Attempts_Archive table

IF COL_LENGTH('Quiz_Participants_Past_Attempts_Archive', 'Identity_Result_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_Archive]
            ADD
                Identity_Result_Score decimal(18, 2) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_Archive', 'Identity_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_Archive]
            ADD
                Identity_Result nvarchar(50) NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_Archive', 'Identity_Updated_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_Archive]
            ADD
                Identity_Updated_By int NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_Archive', 'Identity_Updated_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_Archive]
            ADD
                Identity_Updated_On datetime NULL
    END
GO

IF COL_LENGTH('Quiz_Participants_Past_Attempts_Archive', 'Modified_Result') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Quiz_Participants_Past_Attempts_Archive]
            ADD
                Modified_Result nvarchar(50) NULL
    END
GO
