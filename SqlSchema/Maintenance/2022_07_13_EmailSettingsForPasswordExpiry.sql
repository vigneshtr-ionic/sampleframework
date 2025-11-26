IF NOT EXISTS (Select Email_Type_Id from Constants_Email_Types where Email_Type_Id = 90)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
	90,
	'When a User password is expired',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/PasswordExpiredNotificationEmail.html',
	'passwordResetLink,firstName,lastName',
	'Your Password reset link for Disprz',
	'Dear {{firstName}} {{lastName}},<br /><br />Your Password has expired.<br /><br />Click on this <a href="{{passwordResetLink}}">link</a> to generate a new password.<br /><br />Please note that this link will expire in 30 minutes. If for some reason you are unable to open the link, just copy the following link {{passwordResetLink}} and paste in a new browser tab.',
	'Happy learning and collaboration with Disprz!<br/><br/>The Disprz Team',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{"category":"General","categoryOrder":1}',
	NULL
	)
END
GO