IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 77)
BEGIN
INSERT INTO Constants_Email_Types VALUES (77,'When a {term_learner_1} self-enrols to a {term_selfpaced_module_1}',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SelfPacedModuleSelfenrollmentNotification.html',
'skillName,learnerName,selfpacedModuleName,courseTypeName,dueDate,moduleDescription,moduleTerminology',
'Enrolled to - {{selfpacedModuleName}}!!',
'Dear {{learnerName}},<br/><br/>Thank you for enrolling to the {{moduleTerminology}} <b>''{{selfpacedModuleName}}''</b> under the {{courseTypeName}} <b>{{skillName}}</b>.',
'Please complete the {{moduleTerminology}} by {{dueDate}}.<br/><br/>Happy Learning!',
'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png',
'{"category":"{term_selfpaced_module_1}","categoryOrder":2}',NULL)
END