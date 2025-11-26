IF EXISTS(Select top 1 * from Constants_Email_Types where Email_Type_Id = 1)

 UPDATE Constants_Email_Types set
	Email_Type_Description =  N'A user has been added to a {term_skill_short_1}',
	Template_File_Path = N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SkillAssignmentNotification.html',
	Email_Placeholders = N'skillName,learnerName,selfpacedModuleName,courseTypeName,moduleDescription,skillImageUrl,modulesTerminology,
skillTerminology,moduleList',
	Email_Subject = N'You have been added to a {{skillTerminology}}',
	Email_Header_Text = N'You have been assigned to a new {{skillTerminology}} titled : <b>{{skillName}}</b>.',
	Email_Footer_Text = N'Please complete these {{modulesTerminology}} by their due dates. ',
	Email_Footer_Image = N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png',
	Configuration_MetaData = N'{}'
 where Email_type_Id = 1

ELSE

INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path],
[Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image],
[Configuration_MetaData]) VALUES (1, N'A user has been added to a {term_skill_short_1}', 
N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SkillAssignmentNotification.html', 
N'skillName,learnerName,selfpacedModuleName,courseTypeName,moduleDescription,skillImageUrl,modulesTerminology,
skillTerminology,moduleList', N'You have been added to a {{skillTerminology}}', 
N'You have been assigned to a new {{skillTerminology}} titled : <b>{{skillName}}</b>.',
N'Please complete these {{modulesTerminology}} by their due dates. ',
N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png', N'{}')

GO