UPDATE Constants_Email_Types
SET Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/PasswordResetLinkEmail.html',
    Email_Subject = 'Your Password reset link for Disprz',
	Email_Header_Text = 'Dear {{firstName}} {{lastName}},<br /><br />Forgot your password? Don''t worry, we''ll help you set another.<br /><br />Click on this <a href="{{passwordResetLink}}">link</a> to generate a new password.<br /><br />Please note that this link will expire in 30 minutes. If for some reason you are unable to open the link, just copy it and paste in a new browser tab.'
WHERE Email_Type_Id = 19
GO
