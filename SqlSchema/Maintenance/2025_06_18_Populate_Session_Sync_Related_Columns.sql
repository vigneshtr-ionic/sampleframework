IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Sync_Type'
)
BEGIN
    ALTER TABLE Batch_Sessions ADD Attendance_Sync_Type INT NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Sync_Status'
)
BEGIN
    ALTER TABLE Batch_Sessions ADD Attendance_Sync_Status INT NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Sync_Initiated_Time'
)
BEGIN
    ALTER TABLE Batch_Sessions ADD Sync_Initiated_Time DATETIME NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Sync_Completed_Time'
)
BEGIN
    ALTER TABLE Batch_Sessions ADD Sync_Completed_Time DATETIME NULL

END
GO


IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
   ALTER TABLE Batch_Sessions ADD Attendance_Marked_By INT NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    ALTER TABLE Batch_Sessions ADD Attendance_Marked_On DATETIME NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Sync_Type'
)
BEGIN

    ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Sync_Type INT NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Sync_Status'
)
BEGIN
    ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Sync_Status INT NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Sync_Initiated_Time'
)
BEGIN

    ALTER TABLE Batch_Sessions_DELETED ADD Sync_Initiated_Time DATETIME NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Sync_Completed_Time'
)
BEGIN

    ALTER TABLE Batch_Sessions_DELETED ADD Sync_Completed_Time DATETIME NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
    ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Marked_By INT NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Marked_On DATETIME NULL
END
GO



IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Sync_Type'
)
BEGIN

    ALTER TABLE Batch_Sessions_Archive ADD Attendance_Sync_Type INT NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Sync_Status'
)
BEGIN

    ALTER TABLE Batch_Sessions_Archive ADD Attendance_Sync_Status INT NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Sync_Initiated_Time'
)
BEGIN

    ALTER TABLE Batch_Sessions_Archive ADD Sync_Initiated_Time DATETIME NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Sync_Completed_Time'
)
BEGIN
    ALTER TABLE Batch_Sessions_Archive ADD Sync_Completed_Time DATETIME NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
   ALTER TABLE Batch_Sessions_Archive ADD Attendance_Marked_By INT NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    ALTER TABLE Batch_Sessions_Archive ADD Attendance_Marked_On DATETIME NULL
END
GO