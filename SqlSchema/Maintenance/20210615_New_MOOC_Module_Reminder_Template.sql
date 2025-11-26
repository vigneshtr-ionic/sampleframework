IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 76)
BEGIN
INSERT INTO Constants_Email_Types VALUES(76,'Reminder for {term_mooc_module_1} Completion','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SelfPacedModuleAssignmentNotification.html','moduleName,moduleTypeName,skillName,learnerFirstName,learnerLastName,providerName',
'Reminder to complete {{moduleTypeName}}',
'Dear {{learnerFirstName}} {{learnerLastName}},<br/><br/>This email is to remind you that the below mentioned {{moduleTypeName}} is due for completion by you:<br/><br/>{{moduleTypeName}} name: <b>{{moduleName}}</b><br/>Provider: <b>{{providerName}}</b><br/><br/>Kindly complete the {{moduleTypeName}} at the earliest.',
'<br/><br/>Enjoy learning on the platform!<br/><br/>Regards, <br/> Administrator<br/><br/><i>This is an automated email. Please do not reply to this email.</i>',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"{term_mooc_module_1}","categoryOrder":50}',
NULL)
END
GO