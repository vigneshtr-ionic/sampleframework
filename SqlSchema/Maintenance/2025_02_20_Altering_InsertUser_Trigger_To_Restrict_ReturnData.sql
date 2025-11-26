IF EXISTS (SELECT 1 FROM sys.triggers WHERE name = 'TrgAfterInsert_Users' AND parent_id = OBJECT_ID('dbo.Users'))
BEGIN
    PRINT 'Altering trigger [dbo].[TrgAfterInsert_Users]...';

    EXEC('
        ALTER TRIGGER [dbo].[TrgAfterInsert_Users]
        ON [dbo].[Users]
        FOR INSERT
        AS  
        BEGIN
            -- Prevents the trigger from returning any data
            SET NOCOUNT ON;

            -- Update Display_Name after insertion  
            UPDATE Users  
            SET Display_Name = CONCAT(First_Name, '' '', Last_Name)  
            WHERE User_Id IN (SELECT User_Id FROM inserted);  
        END
    ');

    PRINT 'Trigger [dbo].[TrgAfterInsert_Users] altered successfully.';
END
ELSE
BEGIN
    PRINT 'Trigger [dbo].[TrgAfterInsert_Users] does not exist.';
END

GO