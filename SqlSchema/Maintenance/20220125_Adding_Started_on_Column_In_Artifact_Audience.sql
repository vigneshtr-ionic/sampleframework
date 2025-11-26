IF COL_LENGTH('Artifact_Audiences', 'Started_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Artifact_Audiences]
            ADD Started_On datetime NULL
    END
GO

IF COL_LENGTH('Artifact_Audiences_DELETED', 'Started_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Artifact_Audiences_DELETED]
            ADD Started_On datetime NULL
    END
GO