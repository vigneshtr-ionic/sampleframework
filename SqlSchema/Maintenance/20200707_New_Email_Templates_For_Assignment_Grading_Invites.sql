IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 60)
BEGIN
INSERT INTO Constants_Email_Types VALUES(60,'When a {term_skillmaster_1} is invited to evaluate a Subjective Assessment',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/AssignmentGradingInvite.html',
'trainerName,assignmentName,selfpacedModuleName,courseTypeName,dueDate,moduleDescription',
'Your invite to evaluate the subjective assessment - {{assignmentName}}',
'Dear {{trainerName}},<br/><br/>You have been invited to evaluate the subjective assessment <b>{{assignmentName}}</b> under the {{courseTypeName}} <b>{{selfpacedModuleName}}.</b> You will be notified as and when learners submit their responses to this assessment.</b>',
'Happy learning and collaboration with Disprz!<br /><br />The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Subjective Assessments","categoryOrder":7}',
'{"Email_Type_Description":{"bh-ind":"bh-ind - Your invite to evaluate the subjective assessment - {{assignmentName}}","th":"th - Your invite to evaluate the subjective assessment - {{assignmentName}}"}}'
)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 61)
BEGIN
INSERT INTO Constants_Email_Types VALUES(61,'Notifying evaluators when a {term_learner_1} submits his/her response for a Subjective Assessment',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/AssignmentResponseReceived.html',
'trainerName,learnerName,assignmentName,selfpacedModuleName,courseTypeName,dueDate,moduleDescription',
'New submission on subjective assessment - {{assignmentName}}',
'Dear {{trainerName}},<br/><br/>A new response has been received on the subjective assessment <b>{{assignmentName}}</b> under the {{courseTypeName}} <b>{{selfpacedModuleName}}</b> from <b>{{learnerName}}</b>.<br /><br />Please click on the button below to provide your assessment on this submission.',
'Happy learning and collaboration with Disprz!<br /><br />The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Subjective Assessments","categoryOrder":7}',
'{"Email_Type_Description":{"bh-ind":"bh-ind - New submission on subjective assessment - {{assignmentName}}","th":"th - New submission on subjective assessment - {{assignmentName}}"}}'
)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 62)
BEGIN
INSERT INTO Constants_Email_Types VALUES(62,'Notifying a {term_learner_1} when a {term_skillmaster_1} evaluate his/her response to a Subjective Assessment',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/AssignmentGradeReceived.html',
'learnerName,assignmentName,selfpacedModuleName,courseTypeName,trainersTerminology,dueDate,moduleDescription',
'New evaluation received on subjective assessment - {{assignmentName}}',
'Dear {{learnerName}},<br/><br/>You have received a grade / evaluation on your submission for the subjective assessment <b>{{assignmentName}}</b> under the {{courseTypeName}} <b>{{selfpacedModuleName}}</b> from one of the {{trainersTerminology}}.<br/><br/>Please click on the button below to check the feedback received.',
'Happy learning and collaboration with Disprz!<br /><br />The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Subjective Assessments","categoryOrder":7}',
'{"Email_Type_Description":{"bh-ind":"bh-ind - New evaluation received on subjective assessment - {{assignmentName}}","th":"th - New evaluation received on subjective assessment - {{assignmentName}}"}}'
)
END
GO