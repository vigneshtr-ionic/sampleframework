IF EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 52)
BEGIN
    UPDATE Constants_Notification_Types
    SET Notification_Text = 'A reminder to complete the survey named - {0}. The due date to complete this is {1}.'
    WHERE Notification_Type_Id = 52;
END
Go