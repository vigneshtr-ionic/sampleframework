IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 59)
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
(59,
'{term_learner_n} have been removed from a {term_journey_1}',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/JourneyUnAssignedNotification.html',
'journeyName,journeyDescription,journeyTerminology,modulesTerminology',
'You have been removed from a {{journeyTerminology}}','Hi {{learnerName}}',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{}',
'{"Email_Type_Description":{"bh-ind":"bh-ind - You have been removed from a {{journeyTerminology}}","th":"th - You have been removed from a {{journeyTerminology}}"}}'
)
END

GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 40)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
('JOURNEY_UNASSIGNED','You have been unenrolled from the {term_journey_1} ''{0}''.',null,'{"Notification_Text":{"bh-ind":"BH - You have been unenrolled from the {term_journey_1} ''{0}''.","th":"TH - You have been unenrolled from the {term_journey_1} ''{0}''."}}');
END
GO

UPDATE Constants_Notification_Types SET Locale_Settings = '{"Notification_Text":{"bh-ind":"BH - You have been unenrolled from the {term_journey_1} ''{0}''.","th":"TH - You have been unenrolled from the {term_journey_1} ''{0}''."}}' WHERE Notification_Type_Id = 40
GO

UPDATE Constants_Email_Types SET Email_Placeholders = 'journeyName,journeyImageUrl,journeyDescription,journeyTerminology,modulesTerminology,learnerName' WHERE Email_Type_Id = 59
GO