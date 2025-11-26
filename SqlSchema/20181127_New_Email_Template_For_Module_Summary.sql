INSERT [dbo].[Constants_Email_Types] (
	[Email_Type_Id], 
	[Email_Type_Description], 
	[Template_File_Path], 
	[Email_Placeholders], 
	[Email_Subject], 
	[Email_Header_Text], 
	[Email_Footer_Text], 
	[Email_Footer_Image],
	[Configuration_MetaData]
	) 
VALUES (
	33, 
	N'{term_module_n} summary', 
	N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ModuleSummary.html', 
	N'learnerName,companyName', 
	N'Module summary for {{emailDate}}', 
	N'Hi {{learnerName}},<br/><br/>We hope you are enjoying your experience on {{companyName}} and are learning new things everyday.<br/><br/>Below you will see a quick snapshot of your learning vis-a-vis other users on the platform.<br/><br/>', 
	N'Please make sure you complete these courses in time, completing courses also gets you more points and brings you up on the leaderboard.<br/><br/>Happy Learning!<br/><br/>Team {{companyName}}', 
	N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png',
	N'{"timerConfig":"* * * * 0-6","toCopyManager":false}'
	)
GO




