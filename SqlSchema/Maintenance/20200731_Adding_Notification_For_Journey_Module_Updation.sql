IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 63)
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
 Configuration_MetaData, 
 Locale_Settings)
VALUES 
(63,
'When a {term_journey_1} is updated.',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/JourneyUpdatedNotification.html',
'journeyName,journeyDescription,journeyTerminology,modulesTerminology',
'Changes in your {{journeyTerminology}} - "{{journeyName}}"','Hi {{learnerName}},<br/><br/><br/> Some changes have been made to your {{journeyTerminology}} <b>{{journeyName}}</b>',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{}',
'{"Email_Type_Description":{"bh-ind":"bh-ind - When a {term_journey_1} is updated.","th":"th - When a {term_journey_1} is updated."}}'
);
END

GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 41)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
('JOURNEY_UPDATED',' Some changes have been made to your {term_journey_1}: ''{0}''.',null,'{"Notification_Text":{"bh-ind":"BH - Some changes have been made to your {term_journey_1}: ''{0}''.","th":"Some changes have been made to your {term_journey_1}: ''{0}''."}}');
END
GO


UPDATE Constants_Email_Types SET Email_Placeholders = 'journeyName,journeyDescription,journeyTerminology,modulesTerminology,moduleTerminology,moduleList,skillName,moduleType,skillTerminology,learnerName' WHERE Email_Type_Id = 63
GO