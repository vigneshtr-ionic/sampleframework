IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 42)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
('ASSIGNMENT_REOPENED','Your subjective assessment \"{0}\" under \"{1}\" have been reopened.',null,'');
END
GO


UPDATE Constants_Notification_Types
SET Notification_Text = 'Your subjective assessment "{0}" under "{1}" has been reopened.'
WHERE Notification_Type_Id = 42
GO