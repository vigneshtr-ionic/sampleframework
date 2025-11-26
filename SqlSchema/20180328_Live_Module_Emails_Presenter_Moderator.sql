
INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image]) 
VALUES (20, 
N'A User is chosen to present a {term_live_module_1}', 
N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/PresenterLiveModuleInvite.html', 
N'skillName,learnerName,courseTypeName', 
N'Live module scheduled for {{skillName}}', 
N'Dear {{learnerName}},<br/><br/>Please note that a live module has been scheduled for you to present, under your {{courseTypeName}}:', 
N'You can also present the live module by logging into the course.<br/><br/>Happy Learning!', 
N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO

INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image]) 
VALUES (21, 
N'They are invited to moderate a {term_live_module_1}', 
N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ModeratorLiveModuleInvite.html', 
N'skillName,learnerName,courseTypeName', 
N'Live module scheduled for {{skillName}}', 
N'Dear {{learnerName}},<br/><br/>Please note that a live module has been scheduled for you to moderate, under your {{courseTypeName}}:', 
N'You can also moderate the live module by logging into the course.<br/><br/>Happy Learning!', 
N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO