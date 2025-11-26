/*
This script checks if the Removed_On columns don't exist in the Modules and Modules_Deleted table. 
If any of them is missing, it adds these columns to the table with the specified data types
*/

IF COL_LENGTH('Modules','Removed_On') IS NULL
BEGIN
    ALTER TABLE [dbo].[Modules] 
        ADD Removed_On [datetime] NULL
END
GO

IF COL_LENGTH('Modules_Deleted','Removed_On') IS NULL 
BEGIN
    ALTER TABLE [dbo].[Modules_Deleted] 
        ADD Removed_On [datetime] NULL
END
GO