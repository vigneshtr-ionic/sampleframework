IF COL_LENGTH('Constants_Notification_Types', 'Is_Enabled') IS NULL
    BEGIN
        ALTER TABLE Constants_Notification_Types
            ADD Is_Enabled bit not null DEFAULT 1
    END
GO