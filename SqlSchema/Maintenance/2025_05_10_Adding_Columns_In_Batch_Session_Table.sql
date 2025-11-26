IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Created_By'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions ADD Created_By INT NULL');

	EXEC('
		UPDATE bs
		SET bs.Created_By = mb.Created_By
		FROM Batch_Sessions bs
		JOIN Module_Batches mb ON bs.Batch_id = mb.Batch_id;
	');

END
GO
IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Created_By'
)
BEGIN

    EXEC('ALTER TABLE Batch_Sessions_DELETED ADD Created_By INT NULL');

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions ADD Attendance_Marked_By INT NULL');
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions ADD Attendance_Marked_On DATETIME NULL');
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Marked_By INT NULL');
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Marked_On DATETIME NULL');
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions_Archive ADD Attendance_Marked_By INT NULL');
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions_Archive ADD Attendance_Marked_On DATETIME NULL');
END
GO