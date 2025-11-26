IF OBJECT_ID ('Constants_WhatsApp_Notifications', 'U') IS NOT NULL
BEGIN
	-- Re-inserting the notification msg templates per correct placeholder format
	DELETE FROM Constants_Whatsapp_notifications;
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (1, N'WA_USER_WELCOME',N'Welcome Notification sent to users with their login credentials',N'User Accounts',N'Hi {{FirstName}} {{LastName}}!\n\nYour credentials for the {{AppName}} app are:\n\nUser Name : {{UserName}}\nPassword : {{Password}}\n\nPlease download the app at {{AppUrl}}.\n\nThanks','4564429')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (2, N'WA_MODULE_ASSIGNMENT',N'Notifying {term_learner_n} on {term_selfpaced_module_1} assignment',N'{term_selfpaced_module_n}',N'Hi {{FirstName}} {{LastName}}!\n\nYou have been assigned the {term_module_1} "{{ModuleName}}" which is due on {{DueDate}}.\n\nYou can access the {term_module_1} here {{ModuleUrl}}.\n\nThanks','4564431')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (3, N'WA_MODULE_REMINDER',N'Reminding {term_learner_n} on their pending {term_selfpaced_module_n}',N'{term_selfpaced_module_n}',N'Hi {{FirstName}} {{LastName}}! This is a reminder that your {term_module_1} "{{ModuleName}}" on {{AppName}}, is due in {{DueDays}} days, on {{DueDate}}.\n\nPlease complete the {term_module_1} now by clicking here - {{ModuleUrl}}.\n\nThanks','4600689')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (4, N'WA_FORGOT_PASSWORD',N'Intimation of forgotten password on a user account',N'User Accounts',N'Hi {{FirstName}} {{LastName}}! We just received a request on {{AppName}} to reset your password. Please click this link - {{PasswordResetLink}} - to set a new password for yourself. This link is timed and will expire in 30 minutes, for security purposes.\n\nThanks','4601037')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (5, N'WA_WELCOME_WITH_RESET_PASSWORD',N'Intimation of password reset link on a user account',N'User Accounts',N'Hi {{FirstName}} {{LastName}}! Welcome to the {{AppName}} app. Use this link to set up your password - {{ResetPasswordUrl}} - and proceed to start your journey with {{AppName}}. Please note that your {{AppName}} User ID is: {{UserName}}\n\nThanks','4601035')

END

GO

IF (Select JSON_VALUE(Setting_Value,'$.webEntitlements.isWhatsAppNotificationsEnabled') from Application_Settings Where Setting_Id = 33) IS NULL
BEGIN
	PRINT 'Updating WhatsApp enablement under System Config...';
	Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.isWhatsAppNotificationsEnabled',  cast(0 as bit)) Where Setting_Id = 33
END
ELSE
	PRINT 'WhatsApp enablement already updated in System Config...';
GO

IF (Select JSON_VALUE(Setting_Value,'$.smsProviderConfiguration.enabled') from Application_Settings Where Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Updating SMS configuration under System Config...';
	Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.smsProviderConfiguration.enabled',  cast(0 as bit)) Where Setting_Id = 42
END
ELSE
	PRINT 'SMS configuration already updated in System Config...';
GO
