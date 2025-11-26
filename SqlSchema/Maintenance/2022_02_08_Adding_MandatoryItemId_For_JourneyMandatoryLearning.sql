IF COL_LENGTH('Journey_Mandatory_Learning', 'Mandatory_Item_Id') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_Mandatory_Learning]
            ADD Mandatory_Item_Id INT IDENTITY
    END
GO
