IF NOT EXISTS (Select Email_Type_Id from Constants_Email_Types where Email_Type_Id = 89)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
	89,
	'Classroom module completion',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/ModuleCompletionCertificate.html',
	'moduleName,moduleTerminology,moduleCompletionDate,userFullName',
	'Completion Certificate for {{moduleName}}',
	'Dear {{userFullName}},<br/><br/>',
	'<br/><br/><b>All the best,</b><br/> Administrator<br/><br/>',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{"category":"Issue Certificates as attachments", "categoryOrder": 51}',
	NULL
	)
END
GO