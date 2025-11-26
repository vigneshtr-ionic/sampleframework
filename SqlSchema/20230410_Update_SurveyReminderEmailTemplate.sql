Update Constants_Email_Types
SET 
	Template_File_Path = 'https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SurveyReminder.html',
	Email_Header_Text = N'Hi {{evaluatorName}},

A gentle reminder to complete the survey - <b>{{evaluationName}}</b> which is due on <b>{{evaluationDueDate}}</b>. Request you to complete it at the earliest possible time.',
	Email_Footer_Text = N'For questions or clarifications, please reach out to <a href="mailto:support@disprz.com">support@disprz.com</a>. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!

Regards, 
Customer Success Team 
The Disprz Team'
WHERE Email_Type_Id = 74