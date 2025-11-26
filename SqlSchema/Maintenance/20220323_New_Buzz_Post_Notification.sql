IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 85)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData)
VALUES 
(85,
'Notifying {term_learner_n} on new Buzz Post',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/BuzzPostNotification.html',
'learnerName,senderName,buzzPostData,buzzPostUrl',
'You have a new post from {{senderName}}',
'Dear {{learnerName}},<br/><br/><b>{{senderName}}</b> has sent a message to which you are a recipient.',
'<br/><br/>Regards,<br/>Administrator<br/><br/><i> Please do not reply back to this automated email.</i>',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{}'
)
END
GO