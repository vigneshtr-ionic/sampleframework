IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 58)
BEGIN
INSERT INTO Constants_Email_Types VALUES(58,'When a user is invited to attend a {term_classroom_module_1} Batch','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomBatchInviteNotification.html','learnerFirstName,learnerLastName,classroomModuleName,moduleTypeName,batchName',
'You are invited to a batch in {{moduleTypeName}} - {{classroomModuleName}}',
'Dear {{learnerFirstName}} {{learnerLastName}},<br/><br/>You have been invited to attend the batch {{batchName}} under "{{classroomModuleName}}".',
'Looking forward to seeing you there.<br/><br/>The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"{term_classroom_module_1}","categoryOrder":3}',
NULL)
END
GO