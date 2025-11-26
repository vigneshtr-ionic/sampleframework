UPDATE Constants_Email_Types SET Email_Type_Description = N'A {term_selfpaced_module_1} has been published to {term_learner_*}' WHERE Email_Type_Id = 2
UPDATE Constants_Email_Types SET Email_Type_Description = N'{term_learner_*} get invited to a {term_live_module_1}' WHERE Email_Type_Id = 3
UPDATE Constants_Email_Types SET Email_Type_Description = N'A presenter starts a {term_live_module_1}' WHERE Email_Type_Id = 4

INSERT [dbo].[Constants_Email_Types] (
	[Email_Type_Id], 
	[Email_Type_Description], 
	[Template_File_Path], 
	[Email_Placeholders], 
	[Email_Subject], 
	[Email_Header_Text], 
	[Email_Footer_Text], 
	[Email_Footer_Image]) 
VALUES (
	5, 
	N'A user account has been created for them', 
	N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html', 
	N'FirstName,LastName,clientName,clientWebUrl,clientAndroidAppUrl,UserName,Password', 
	N'Your invite to {{clientName}} Learntron', 
	N'Dear {{FirstName}} {{LastName}},<br /><br />You have been invited to {{clientName}} Learntron, a new mobile-enabled platform for dispersed workforce training and enablement. You can use {{clientName}} Learntron to get bite-sized training material, for live training and to stay socially connected with your team and leadership. <br /><br />You can access {{clientName}} Learntron from your browser <a href="{{clientWebUrl}}"> here</a>, or download the mobile app from Google Play <a href="{{clientAndroidAppUrl}}">here</a>.<br /><br />Your credentials are:<br /><br />Username - {{UserName}}<br />Password - {{Password}}<br /><br />Do remember to change your profile picture and password by clicking on the round icon to the left of your name on the top bar as soon as you login.', 
	N'Happy learning and collaboration with {{clientName}} Learntron!<br /><br />The {{clientName}} Team', 
	N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO
