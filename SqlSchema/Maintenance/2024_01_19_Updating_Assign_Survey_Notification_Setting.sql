
UPDATE Constants_Notification_Types
SET Notification_Text = 'You have been chosen to respond to the survey ''{0}''',
	Locale_Settings = JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد اخترت الرد على الاستبيان {0}')
WHERE Notification_Type_Id = 48
GO
