SET IDENTITY_INSERT Constants_Notification_Types ON
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 77)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES (77,'ILT_BULK_UPLOAD_ERROR','We were unable to process your file due to one or more errors. No Classroom Modules have been created from this file. Please download the excel to find & correct the errors.',
NULL,NULL,1,'When there are errors in the uploaded excel for bulk {term_classroom_module_1} creation')
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 78)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES (78,'ILT_BULK_UPLOAD_SUCCESS','All the uploaded {term_classroom_module_n} have been successfully created!',
NULL,NULL,1,'When bulk {term_classroom_module_1} creation is completed')
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 82)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES (82,'ILT_USER_BULK_UPLOAD_ERROR','We were unable to process your file due to one or more errors. No learners were mapped to classroom modules. Please download the excel to find & correct the errors.',
NULL,NULL,1,'When there are errors in the uploaded excel for bulk {term_classroom_module_1} user map')
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 83)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES (83,'ILT_USER_BULK_BULK_UPLOAD_SUCCESS','All the learners are mapped to the respective batches successfully!',
NULL,NULL,1,'When bulk {term_classroom_module_1} user map is completed')
END
GO


SET IDENTITY_INSERT Constants_Notification_Types OFF
GO



