IF NOT EXISTS(SELECT TOP 1 * FROM Constants_Email_Types WHERE Email_Type_Id = 95)
BEGIN
	INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image], [Configuration_MetaData], [Locale_Settings]) VALUES (95, N'Added to an ILT Session', N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/clientTemplates/IltSessionInvite.html', N'classroomModuleName,joinLink', N'You have been added to a session', N'Dear All,<br /><br />You have been invited to the following training session - <b>{{classroomModuleName}}</b>.<br /><br />Request you to accept the invite & connect 5 mins prior to the scheduled time.<br /><br />Kindly click on the below link to connect to the training session.<br /><br /> <br /><br />{{#if joinLink}}Link - {{joinLink}}<br /><br />{{/if}}<b>This is a mandatory Training.</b>', N'<br/><br/>Happy Learning!', N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png', N'{"category":"{term_classroom_module_1}","categoryOrder":3}', N'{"Email_Type_Description":{"bh-ind":"Dia telah ditambahkan sebagai peserta di {term_classroom_module_1}","th":""}}')
END
GO

IF NOT EXISTS(SELECT TOP 1 * FROM Client_Email_Settings WHERE Email_Type_Id = 95)
BEGIN
	INSERT INTO Client_Email_Settings (Email_Type_Id,Is_Enabled,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image) values (95,1,'','','','')
END
GO