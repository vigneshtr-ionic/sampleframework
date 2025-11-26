INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], 
[Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text],
 [Email_Footer_Text], [Email_Footer_Image], [Configuration_MetaData]) VALUES
  (45, N'When due date of a {term_module_1} has been changed',
   N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
    N'moduleName,moduleTypeName,skillName,learnerFirstName,learnerLastName,dueDate', N'{{moduleName}} - Due date change Notification', 
	N'Dear {{learnerFirstName}} {{learnerLastName}}<br /><br />The due date for the {{moduleTypeName}} titled {{moduleName}} has been reset to {{dueDate}}.<br /><br />We still recommend you complete this module in time. ',
	 N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', 
	 N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png', NULL)
GO





INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], 
[Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text],
 [Email_Footer_Text], [Email_Footer_Image], [Configuration_MetaData]) VALUES
  (46, N'When progress of a {term_module_1} reset',
   N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
    N'moduleName,moduleTypeName,skillName,learnerFirstName,learnerLastName,dueDate', N'{{moduleName}} - Progress reset Notification', 
	N'Dear {{learnerFirstName}} {{learnerLastName}}<br /><br />The progress on your {{moduleTypeName}} titled {{moduleName}} has been reset. Your progress has been lost and you will need to reattempt the {{moduleTypeName}}.<br /><br />If you have any questions, please reach out to your HR or learning & development team.',
	 N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', 
	 N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png', NULL)
GO




INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], 
[Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text],
 [Email_Footer_Text], [Email_Footer_Image], [Configuration_MetaData]) VALUES
  (47, N'When a {term_learner_1} un enrolled from a {term_module_1}',
   N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
    N'moduleName,moduleTypeName,skillName,learnerFirstName,learnerLastName,dueDate', N'{{moduleName}} - Unenroll Notification', 
	N'Dear {{learnerFirstName}} {{learnerLastName}}<br /><br />You have been unenrolled from {{moduleName}}. This course will no longer appear in your {{moduleTypeName}} list.<br /><br />If you have any questions, please reach out to your HR or learning & development team.',
	 N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', 
	 N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png', NULL)
GO



