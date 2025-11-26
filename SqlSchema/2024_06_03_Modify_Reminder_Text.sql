IF EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 53)
BEGIN
    UPDATE Constants_Notification_Types
    SET Notification_Text = 'A reminder to complete the survey named - {0}.'
    WHERE Notification_Type_Id = 53;
END
Go
