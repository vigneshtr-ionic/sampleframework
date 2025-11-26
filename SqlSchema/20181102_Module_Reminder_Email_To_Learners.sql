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
           (32
           ,'{term_module_n} are due/upcoming'
           ,'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ReminderEmailTemplateToUserGrid.html'
           ,'learnerName,clientWebUrl,UserName,Password '
           ,'Reminder on pending/upcoming Modules'
           ,'Dear {{learnerName}},<br/><br/>This is a gentle reminder that the following modules have been assigned to you and are due/upcoming on the below-mentioned dates.'
           ,'You can access these modules from your browser <a href="{{clientWebUrl}}">here</a>. <br /><br />Your platform credentials are below:<br /><br />Username - {{UserName}}<br />Password - {{Password}}<br /><br />Kindly make sure to complete your pending modules if any or save the dates for your upcoming events.<br/><br/>Happy Learning!'
           ,'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')

		   GO