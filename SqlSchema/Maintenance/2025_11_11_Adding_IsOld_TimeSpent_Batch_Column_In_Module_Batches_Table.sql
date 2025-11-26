-- Add column if not exists in Module_Batches
IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Module_Batches'
      AND COLUMN_NAME = 'IsOld_TimeSpent_Batch'
)
BEGIN
    ALTER TABLE Module_Batches 
        ADD IsOld_TimeSpent_Batch BIT NOT NULL DEFAULT 0;
END
GO

-- Update all existing rows to 1 (mark as old)
UPDATE Module_Batches
SET IsOld_TimeSpent_Batch = 1;
GO

-- Add column if not exists in Module_Batches_Deleted
IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Module_Batches_Deleted'
      AND COLUMN_NAME = 'IsOld_TimeSpent_Batch'
)
BEGIN
    ALTER TABLE Module_Batches_Deleted 
        ADD IsOld_TimeSpent_Batch BIT NOT NULL DEFAULT 0;
END
GO

-- Update all existing deleted rows to 1 as well
UPDATE Module_Batches_Deleted
SET IsOld_TimeSpent_Batch = 1;
GO
