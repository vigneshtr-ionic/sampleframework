SET IDENTITY_INSERT Constants_Notification_Types ON 
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 54)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(54,'ASSIGNMENT_GRADED','You have received a grade on your subjective assessment "{0}" under the {term_module_1} "{1}"',null,'');
END
GO

SET IDENTITY_INSERT Constants_Notification_Types OFF 
GO