IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 82)
BEGIN
	INSERT INTO Constants_Email_Types VALUES(82,'When a Pass criteria update affecting the Quiz result',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/QuizResultUpdatedNotification.html',
	'completedOn,moduleName,skillName,userFullName,skillTerminology,moduleTerminology,oldResult,newResult,isReattemptAllowed,trainerTerminology,moduleUrl',
	'Your Pass Status for an assessment has changed',
	'Dear {{userFullName}},<br/><br/>',
	'<br/><br/><b>Regards,</b><br/> Administrator<br/><br/>',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{}',
	NULL)
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 58)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
('QUIZ_RESULT_CHANGED',' Your Pass Status for an assessment in ''{0}'' has changed. Click here to view the updated result.',null,NULL);
END
GO
