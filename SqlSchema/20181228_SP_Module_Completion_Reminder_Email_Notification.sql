INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description],
 [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text],
  [Email_Footer_Text], [Email_Footer_Image], [Configuration_MetaData]) VALUES
   (48, N'{term_selfpaced_module_1} - Completion reminder',
    N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
	 N'moduleName,moduleTypeName,skillName,learnerFirstName,learnerLastName,dueDate',
	  N'{{moduleName}} - Completion Reminder', N'Dear {{learnerFirstName}} {{learnerLastName}}
	  <br /><br />This is a reminder to complete your {{moduleTypeName}} titled {{moduleName}} due on {{dueDate}}.<br/><br/>Please complete this {{moduleTypeName}} as fast as possible.',
	   N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team',
	    N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png', NULL)
GO