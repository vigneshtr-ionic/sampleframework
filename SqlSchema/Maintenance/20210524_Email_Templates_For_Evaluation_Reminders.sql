IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 70)
BEGIN
INSERT INTO Constants_Email_Types VALUES(70,'A user has not completed a Manager Evaluation/ Feedback','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EvaluationReminders.html','evaluatorName,evaluationName,evaluateeName,evaluationUrl,evaluationDueDate',
'Reminder to complete {{evaluationName}}',
'Hi {{evaluatorName}},<br/><br/>A reminder to complete the 360 degree feedback named - <b>{{evaluationName}}</b>',
'<br/><br/>For questions or clarifications, please reach out to support@disprz.com. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!<br/><br/>Regards, <br/> Customer Success Team<br/> The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
NULL)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 71)
BEGIN
INSERT INTO Constants_Email_Types VALUES(71,'A user has not completed a Peer Evaluation/ Feedback','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EvaluationReminders.html','evaluatorName,evaluationName,evaluateeName,evaluationUrl,evaluationDueDate',
'Reminder to complete {{evaluationName}}',
'Hi {{evaluatorName}},<br/><br/>A reminder to complete the 360 degree feedback named - <b>{{evaluationName}}</b>',
'<br/><br/>For questions or clarifications, please reach out to support@disprz.com. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!<br/><br/>Regards, <br/> Customer Success Team<br/> The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
NULL)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 72)
BEGIN
INSERT INTO Constants_Email_Types VALUES(72,'A user has not completed a Reportee Evaluation/ Feedback','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EvaluationReminders.html','evaluatorName,evaluationName,evaluateeName,evaluationUrl,evaluationDueDate',
'Reminder to complete {{evaluationName}}',
'Hi {{evaluatorName}},<br/><br/>A reminder to complete the 360 degree feedback named - <b>{{evaluationName}}</b>',
'<br/><br/>For questions or clarifications, please reach out to support@disprz.com. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!<br/><br/>Regards, <br/> Customer Success Team<br/> The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
NULL)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 73)
BEGIN
INSERT INTO Constants_Email_Types VALUES(73,'A user has not completed a Self Evaluation/ Feedback','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EvaluationReminders.html','evaluatorName,evaluationName,evaluateeName,evaluationUrl,evaluationDueDate',
'Reminder to complete {{evaluationName}}',
'Hi {{evaluatorName}},<br/><br/>A reminder to complete the 360 degree feedback named - <b>{{evaluationName}}</b>',
'<br/><br/>For questions or clarifications, please reach out to support@disprz.com. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!<br/><br/>Regards, <br/> Customer Success Team<br/> The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
NULL)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 74)
BEGIN
INSERT INTO Constants_Email_Types VALUES(74,'A user has not completed a Standalone Survey','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EvaluationReminders.html','evaluatorName,evaluationName,evaluateeName,evaluationUrl,evaluationDueDate',
'Reminder to complete {{evaluationName}}',
'Hi {{evaluatorName}},<br/><br/>A reminder to complete the general feedback named - <b>{{evaluationName}}</b>',
'<br/><br/>For questions or clarifications, please reach out to support@disprz.com. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!<br/><br/>Regards, <br/> Customer Success Team<br/> The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
NULL)
END
GO



Update Constants_Email_Types SET Email_Type_Description = 'A user is assigned a Manager Evaluation/ Feedback' Where Email_Type_Id = 64
Go

Update Constants_Email_Types SET Email_Type_Description = 'A user is assigned a Peer Evaluation/ Feedback' Where Email_Type_Id = 65
Go

Update Constants_Email_Types SET Email_Type_Description = 'A user is assigned a Reportee Evaluation/ Feedback' Where Email_Type_Id = 66
Go

Update Constants_Email_Types SET Email_Type_Description = 'A user is assigned a Self Evaluation/ Feedback' Where Email_Type_Id = 67
Go

Update Constants_Email_Types SET Email_Type_Description = 'A user is assigned a standalone survey' Where Email_Type_Id = 68
Go


SET IDENTITY_INSERT Constants_Notification_Types ON 
GO
IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 50)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(50,'REMINDER_FOR_EVALUATION','A reminder to complete the 360 degree feedback named - {0}. The due date to complete this is {1}.',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 51)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(51,'REMINDER_FOR_EVALUATION_WITHOUT_DUE_DATE','A reminder to complete the 360 degree feedback named - {0}.',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 52)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(52,'REMINDER_FOR_STAND_ALONE_SURVEY','A reminder to complete the general feedback named - {0}. The due date to complete this is {1}.',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 53)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(53,'REMINDER_FOR_STAND_ALONE_SURVEY_WITHOUT_DUE_DATE','A reminder to complete the general feedback named - {0}.',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

SET IDENTITY_INSERT Constants_Notification_Types OFF 
GO
