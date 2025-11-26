IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 75)
BEGIN
INSERT INTO Constants_Email_Types VALUES(75,'User ID is updated for a User','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html','FirstName,LastName,newUserName,oldUserName',
'New User ID issued on your learning platform',
'Dear {{FirstName}} {{LastName}} ,<br/><br/>As part of a user management exercise, the Administrator of your learning platform has issued you a new User ID.<br/><br/> <b> Your new User ID: {{newUserName}}</b><br/><br/>Continue learning on your learning platform with your new User ID and your existing password. Your previous User ID ( {{oldUserName}} ) is no longer valid. If you have trouble accessing your account or if you have any questions, please speak with your HR manager.',
'<br/><br/>Regards,<br/>Administrator<br/><br/><i> Please do not reply back to this automated email.</i>',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"General","categoryOrder":1}',
NULL)
END
GO