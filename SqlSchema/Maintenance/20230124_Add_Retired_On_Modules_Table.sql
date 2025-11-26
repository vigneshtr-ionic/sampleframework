IF COL_LENGTH('Modules','Is_Retired') IS NULL AND COL_LENGTH('Modules','Retired_On') IS NULL
BEGIN
    ALTER TABLE [dbo].[Modules] 
        ADD Is_Retired bit NULL,
            Retired_On [datetime] NULL
END

IF COL_LENGTH('Modules_Deleted','Is_Retired') IS NULL AND COL_LENGTH('Modules_Deleted','Retired_On') IS NULL
BEGIN                 
    ALTER TABLE [dbo].[Modules_Deleted] 
        ADD Is_Retired bit NULL,
            Retired_On [datetime] NULL
END