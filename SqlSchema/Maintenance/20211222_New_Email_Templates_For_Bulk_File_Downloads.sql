IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 80)
BEGIN
	INSERT INTO Constants_Email_Types VALUES(80,'Downloading attachments in bulk from {term_learner_n} submissions on a subjective assessment, in zipped file format.',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
	'activityName,moduleName,learnerName,submissionCount,zipLink,moduleTerminology',
	'{{activityName}} Submissions Download Link',
	'Dear {{learnerName}},<br/><br/>All submissions for the below subjective assessment have been zipped and is ready for download. <br/><br/> <b>{{moduleTerminology}} Name:</b> {{moduleName}} <br/><br/> <b>Subjective Assessment Activity Name:</b> {{activityName}} <br/><br/><b> Number of Submissions:</b> {{submissionCount}} <br/><br/> Click <a href="{{zipLink}}">here</a> to download.(<b>NOTE:</b> The download link will expire in 48 hours.)',
	'<br/><br/><b>Regards,</b><br/> Administrator<br/><br/>',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{}',
	NULL)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 81)
BEGIN
	INSERT INTO Constants_Email_Types VALUES(81,'Downloading {term_learner_n} certificates in bulk, in zipped file format.',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
	'learnerName,zipLink',
	'Certificates Download Link',
	'Dear {{learnerName}},<br/><br/>The certificates for all learners for whom you triggered a download request, have been zipped and is ready for download. <br/><br/>Click <a href="{{zipLink}}">here</a> to download.(<b>NOTE:</b> The download link will expire in 48 hours.)',
	'<br/><br/><b>Regards,</b><br/> Administrator<br/><br/>',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{}',
	NULL)
END
GO