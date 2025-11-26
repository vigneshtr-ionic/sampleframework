IF COL_LENGTH('Organisation_Meta_Data_Definitions', 'Is_System_Defined') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions]
            ADD Is_System_Defined bit Default 0 NOT NULL
    END
GO

IF COL_LENGTH('Organisation_Meta_Data_Definitions_DELETED', 'Is_System_Defined') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions_DELETED]
            ADD Is_System_Defined bit Default 0 NOT NULL
    END
GO
