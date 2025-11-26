update [Constants_Email_Types] 
SET 
	[Email_Type_Description] = N'Periodic {term_module_1} reminders are ready to be sent out', 
	[Email_Placeholders] = 	N'learnerName,emailDate', 
	[Email_Subject] = N'Your Pending Modules summary for {{emailDate}}', 
	[Email_Header_Text] = 
	N'Hi {{learnerName}},<br/><br/>We hope you are enjoying your experience on Disprz and are learning new things everyday.<br/><br/>Below you will see a quick snapshot of your learning vis-a-vis other users on the platform.<br/><br/>', 
	[Email_Footer_Text] = 
	N'Please make sure you complete these courses in time, completing courses also gets you more points and brings you up on the leaderboard.<br/><br/>Happy Learning!<br/><br/>Team Disprz'
where 	[Email_Type_Id] = 33

update [Constants_Email_Types] 
SET 
[Email_Type_Description] = N'A spot opens up in an existing {term_classroom_module_1} batch that he/she has nominated for'
where 	[Email_Type_Id] = 36

GO
