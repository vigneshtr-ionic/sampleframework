INSERT [dbo].[Constants_Email_Types] (
	[Email_Type_Id], 
	[Email_Type_Description], 
	[Template_File_Path], 
	[Email_Placeholders], 
	[Email_Subject], 
	[Email_Header_Text], 
	[Email_Footer_Text], 
	[Email_Footer_Image] 
	) 
VALUES (
	50, 
	N'a Live Session concludes, with insights on Collaboration activity', 
	N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EndOfSessionEmail.html', 
	N'firstName,lastName,moduleName,skillName,classStartTime,classEndTime', 
	N'Live session summary for session on {{lessonName}} ({{classStartTime}} - {{classEndTime}})', 
	N'<strong>Dear {{firstName}} {{lastName}}</strong>,<br /><br />A live session on <b> {{moduleName}}</b> under your {{skillTypeName}}  <b> {{skillName}} </b> was held and the details of the session are produced below:<br /><br />', 
	N'<br/><br/>Happy Learning!', 
	N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png'
	)
	
GO 