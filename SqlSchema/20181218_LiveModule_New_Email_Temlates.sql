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
	37, 
	N'{term_learner_n} get updated to a {term_live_module_1}', 
	N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/LiveModuleInvite.html', 
	N'skillName,learnerName,courseTypeName', 
	N'Live module updated for {{skillName}}', 
	N'Dear {{learnerName}},<br/><br/>Please note that your live module under your {{courseTypeName}} {{skillName}}, has been updated.', 
	N'You can also join the live module by logging into the course.<br/><br/>Happy Learning!', 
	N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png'
	)
	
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
	38, 
	N'An existing {term_live_module_1} is updated for presenter', 
	N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/PresenterLiveModuleInvite.html', 
	N'skillName,learnerName,courseTypeName', 
	N'Live module updated for {{skillName}}', 
	N'Dear {{learnerName}},<br/><br/>Please note that your live module under your {{courseTypeName}} {{skillName}}, has been updated.', 
	N'You can also present the live module by logging into the course.<br/><br/>Happy Learning!', 
	N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png'
	)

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
	39, 
	N'An existing {term_live_module_1} is updated for moderator', 
	N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ModeratorLiveModuleInvite.html', 
	N'skillName,learnerName,courseTypeName', 
	N'Live module updated for {{skillName}}', 
	N'Dear {{learnerName}},<br/><br/>Please note that your live module under your {{courseTypeName}} {{skillName}}, has been updated.', 
	N'You can also moderate the live module by logging into the course.<br/><br/>Happy Learning!', 
	N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png'
	)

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
	40, 
	N'An existing {term_live_module_1} gets cancelled.', 
	N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/LiveModuleInviteCancellation.html', 
	N'skillName,learnerName,courseTypeName', 
	N'Live module cancelled for {{skillName}}', 
	N'Dear {{learnerName}},<br/><br/>Please note that this live module you were invited to has been cancelled, under your {{courseTypeName}}:', 
	N'<br/><br/>Happy Learning!', 
	N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png'
	)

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
	41, 
	N'An existing {term_live_module_1} gets cancelled for presenter', 
	N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/LiveModuleInviteCancellation.html', 
	N'skillName,learnerName,courseTypeName', 
	N'Live module cancelled for {{skillName}}', 
	N'Dear {{learnerName}},<br/><br/>Please note that this live module you were to present has been cancelled, under your {{courseTypeName}}:', 
	N'<br/><br/>Happy Learning!', 
	N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png'
	)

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
	42, 
	N'An existing {term_live_module_1} gets cancelled for moderator', 
	N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/LiveModuleInviteCancellation.html', 
	N'skillName,learnerName,courseTypeName', 
	N'Live module cancelled for {{skillName}}', 
	N'Dear {{learnerName}},<br/><br/>Please note that this live module you were to moderate has been cancelled, under your {{courseTypeName}}:', 
	N'<br/><br/>Happy Learning!', 
	N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png'
	)
GO
