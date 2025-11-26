IF COL_LENGTH('Evaluation_Audiences', 'Feedback_Skills_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].Evaluation_Audiences
            ADD Feedback_Skills_Score NVARCHAR(MAX)
    END
GO

IF COL_LENGTH('Evaluation_Audiences_Deleted', 'Feedback_Skills_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].Evaluation_Audiences_Deleted
            ADD Feedback_Skills_Score NVARCHAR(MAX)
    END
GO
