IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 69)
BEGIN
INSERT INTO Constants_Email_Types VALUES(69,'When a user completes a {term_classroom_module_1} Batch','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html','learnerFirstName,learnerLastName,classroomModuleName,moduleTypeName,batchName,moduleUrl',
'You have completed the batch in {{moduleTypeName}} - {{classroomModuleName}}',
'Dear {{learnerFirstName}} {{learnerLastName}},<br/><br/>You have completed the {{moduleTypeName}} <b>"{{classroomModuleName}}"</b>. Please click GO TO MODULE to access the training materials and post-reads on the {{moduleTypeName}} - {{classroomModuleName}}.',
'<br/><br/>The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"{term_classroom_module_1}","categoryOrder":3}',
NULL)
END
GO
