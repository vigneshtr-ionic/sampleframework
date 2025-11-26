
GO

SET IDENTITY_INSERT Constants_Notification_Types ON

INSERT INTO [dbo].[Constants_Notification_Types]
           ([Notification_Type_Id]
           ,[Notification_Type_Name]
           ,[Notification_Text]
           ,[MetaData]
           ,[Locale_Settings]
           ,[Is_Enabled]
           ,[Notification_Description])
VALUES (63,'SP_MODULE_REMINDER','The {term_selfpaced_module_1} ''{0}'' is due by {1}',NULL,NULL,1,'Completion reminder has been sent for a {term_selfpaced_module_1}'),
(64,'MOOC_REMINDER','The {term_mooc_module_1} ''{0}'' is pending to complete',NULL,NULL,1,'Completion reminder has been sent for a {term_mooc_module_1}')

SET IDENTITY_INSERT Constants_Notification_Types OFF

GO