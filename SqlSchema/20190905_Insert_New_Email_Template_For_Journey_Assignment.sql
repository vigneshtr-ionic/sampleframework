INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path],
[Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image],
[Configuration_MetaData]) VALUES (52, N'A Journey has been assigned to {term_learner_n}', 
N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/JourneyAssignedNotification.html', 
N'trainerName,journeyName,journeyDescription,learnerName,isAllAtOnce,journeyDuration,modulesTerminology,
isRigid,moduleTerminology,moduleList,name,skillName,moduleType,skillTerminology', N'A Journey has been assigned to you', 
N'Hi {{learnerName}}',
N'Happy Learning!',
N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png', N'{}');
GO