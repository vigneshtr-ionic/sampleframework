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
           (28	
           ,N'He/She added as Trainer for a {term_classroom_module_1}'
           ,N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html'
           ,N'trainerFirstName,trainerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue'
           ,N'{{classroomModuleName}} - Added as Trainer!'
           ,N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your have been added as trainer in the classroom module: {{classroomModuleName}}.<br /><br /><b>Description:</b> {{description}} <br/><b>Date: </b>{{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}.'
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
           (29	
           ,N'An existing {term_classroom_module_1} batch is updated'
           ,N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html'
           ,N'trainerFirstName,trainerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue'
           ,N'{{classroomModuleName}} - Batch updated'
           ,N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />The batch in classroom module: {{classroomModuleName}} in which you were a trainer has been updated.<br/><br/><br/><br/> Below are the <b>New details</b> for your batch:<br /><br/><b>Description:</b> {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}. <br/><br/>We apologise for the inconvenience.'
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
           (30	
           ,N'An existing {term_classroom_module_1} batch is deleted'
           ,N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html'
           ,N'trainerFirstName,trainerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue'
           ,N'{{classroomModuleName}} - Batch removed'
           ,N'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />The batch in classroom module: {{classroomModuleName}} where you were a trainer has been removed.<br /><br/><br/><b>Description:</b> {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}. <br/><br/>We apologise for the inconvenience.'
           ,N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team'
           ,N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO