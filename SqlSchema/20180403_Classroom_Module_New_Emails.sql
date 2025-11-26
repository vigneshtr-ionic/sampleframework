

-- Changes to email content for exiting ILT events

UPDATE Constants_Email_Types
SET Email_Header_Text = N'Hi {{trainerFirstName}} {{trainerLastName}}<br /><br />{{learnerFirstName}} {{learnerLastName}} has self-enrolled for classroom module: {{classroomModuleName}} (under {{skillName}}). Below are the details of participant batch: <br /><br /><b>Description:</b> {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}.',
    Email_Placeholders = N'trainerFirstName,trainerLastName,classroomModuleName,learnerFirstName,learnerLastName,skillName,description,startDateAndTime,endDateAndTime,venue'
WHERE Email_Type_Id = 15



UPDATE Constants_Email_Types
SET Email_Header_Text = N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />You have been added as a {{status}} participant for the classroom module: {{classroomModuleName}} (under {{skillName}}). Below are the details of your batch: <br /><br /><b>Description:</b> {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}.',
    Email_Placeholders = N'classroomModuleName,learnerFirstName,learnerLastName,skillName,description,startDateAndTime,endDateAndTime,venue,status'
WHERE Email_Type_Id = 16



UPDATE Constants_Email_Types
SET Email_Header_Text = N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Please note that your enrolment status for the classroom module: {{classroomModuleName}} (under {{skillName}}) has been changed from {{fromStatus}} to {{toStatus}}. For your reference, below are the details of your batch: <br /><br /><b>Description:</b> {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}.',
    Email_Placeholders = N'classroomModuleName,learnerFirstName,learnerLastName,skillName,description,startDateAndTime,endDateAndTime,venue,fromStatus,toStatus'
WHERE Email_Type_Id = 17


-- New Email types for ILT


INSERT INTO [dbo].[Constants_Email_Types]
           ([Email_Type_Id]
           ,[Email_Type_Description]
           ,[Template_File_Path]
           ,[Email_Placeholders]
           ,[Email_Subject]
           ,[Email_Header_Text]
           ,[Email_Footer_Text]
           ,[Email_Footer_Image])
     VALUES
           (22	
           ,N'He/She self-enrolls for a {term_classroom_module_1} as a confirmed participant'
           ,N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html'
           ,N'learnerFirstName,learnerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue'
           ,N'{{classroomModuleName}} - Participation confirmed!'
           ,N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your participation has been confirmed in the classroom module: {{classroomModuleName}}.<br /><br /><b>Description:</b> {{description}} <br/><b>Date: </b>{{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}.'
           ,N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team'
           ,N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO


INSERT INTO [dbo].[Constants_Email_Types]
           ([Email_Type_Id]
           ,[Email_Type_Description]
           ,[Template_File_Path]
           ,[Email_Placeholders]
           ,[Email_Subject]
           ,[Email_Header_Text]
           ,[Email_Footer_Text]
           ,[Email_Footer_Image])
     VALUES
           (23	
           ,N'He/She self-enrolls for a {term_classroom_module_1} as a waitlisted participant'
           ,N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html'
           ,N'learnerFirstName,learnerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue'
           ,N'{{classroomModuleName}} - Waitlist confirmation'
           ,N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your participation has been waitlisted in the classroom module: {{classroomModuleName}}.<br /><br /><b>Description:</b> {{description}} <br/><b>Date: </b>{{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}. <br/><br/>We thank you for your interest, and we will update you when a confirmed spot opens up.'
           ,N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team'
           ,N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO


INSERT INTO [dbo].[Constants_Email_Types]
           ([Email_Type_Id]
           ,[Email_Type_Description]
           ,[Template_File_Path]
           ,[Email_Placeholders]
           ,[Email_Subject]
           ,[Email_Header_Text]
           ,[Email_Footer_Text]
           ,[Email_Footer_Image])
     VALUES
           (24	
           ,N'A new {term_classroom_module_1} batch is created'
           ,N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html'
           ,N'learnerFirstName,learnerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue,classroomModuleUrl'
           ,N'{{classroomModuleName}} - Confirmed spots available'
           ,N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />You had enrolled as a waitlisted participant in the classroom module: {{classroomModuleName}}.<br /><br/><b>Description:</b> {{description}} <br/><b>Date: </b>{{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}. <br/><br/> There are a few confirmed spots available for this classroom module. Click <a href="{{classroomModuleUrl}}">here</a> to view this classroom module and select a batch.<br/><br/> Hurry!! Confirmations are on first-come-first-serve basis!'
           ,N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team'
           ,N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO


INSERT INTO [dbo].[Constants_Email_Types]
           ([Email_Type_Id]
           ,[Email_Type_Description]
           ,[Template_File_Path]
           ,[Email_Placeholders]
           ,[Email_Subject]
           ,[Email_Header_Text]
           ,[Email_Footer_Text]
           ,[Email_Footer_Image])
     VALUES
           (25	
           ,N'A spot opens up in an existing {term_classroom_module_1} batch that he/she is waitlisted in'
           ,N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html'
           ,N'learnerFirstName,learnerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue,classroomModuleUrl'
           ,N'{{classroomModuleName}} - Confirmed spots available'
           ,N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />You had enrolled as a waitlisted participant in the classroom module: {{classroomModuleName}}.<br /><br /><b>Description:</b> {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}. <br/><br/>There are a few confirmed spots available for this classroom module. Click <a href="{{classroomModuleUrl}}">here</a> to view this classroom module and select a batch.<br/><br/> Hurry!! Confirmations are on first-come-first-serve basis!'
           ,N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team'
           ,N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO


INSERT INTO [dbo].[Constants_Email_Types]
           ([Email_Type_Id]
           ,[Email_Type_Description]
           ,[Template_File_Path]
           ,[Email_Placeholders]
           ,[Email_Subject]
           ,[Email_Header_Text]
           ,[Email_Footer_Text]
           ,[Email_Footer_Image])
     VALUES
           (26	
           ,N'An existing {term_classroom_module_1} batch is deleted'
           ,N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html'
           ,N'learnerFirstName,learnerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue'
           ,N'{{classroomModuleName}} - Batch removed'
           ,N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />The batch in classroom module: {{classroomModuleName}} where you were enrolled as confirmed/waitlisted participant has been removed.<br /><br/><br/><b>Description:</b> {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}. <br/><br/>We apologise for the inconvenience.'
           ,N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team'
           ,N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO

INSERT INTO [dbo].[Constants_Email_Types]
           ([Email_Type_Id]
           ,[Email_Type_Description]
           ,[Template_File_Path]
           ,[Email_Placeholders]
           ,[Email_Subject]
           ,[Email_Header_Text]
           ,[Email_Footer_Text]
           ,[Email_Footer_Image])
     VALUES
           (27	
           ,N'An existing {term_classroom_module_1} batch is updated'
           ,N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html'
           ,N'learnerFirstName,learnerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue'
           ,N'{{classroomModuleName}} - Batch updated'
           ,N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />The batch in classroom module: {{classroomModuleName}} in which you were enrolled as a confirmed/waitlisted participant has been updated.<br/><br/><br/><br/> Below are the <b>New details</b> for your batch:<br /><br/><b>Description:</b> {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}. <br/><br/>We apologise for the inconvenience.'
           ,N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team'
           ,N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO