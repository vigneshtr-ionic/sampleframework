INSERT [dbo].[Constants_Email_Types] (
	[Email_Type_Id], 
	[Email_Type_Description], 
	[Template_File_Path], 
	[Email_Placeholders], 
	[Email_Subject], 
	[Email_Header_Text], 
	[Email_Footer_Text], 
	[Email_Footer_Image]) 
VALUES (
	12, 
	N'A Class is about to commence for {term_student_*}', 
	N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/LiveClassCommencementEmail.html', 
	N'firstName,lastName,liveClassName,courseName,liveClassDate', 
	N'Commencement of {{liveClassName}}', 
	N'<br />Your live class titled <b>{{liveClassName}}</b/> under <b>{{courseName}}</b> {{commencementMessage}}<br /><br />', 
	N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', 
	N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO 

INSERT [dbo].[Constants_Email_Types] (
	[Email_Type_Id], 
	[Email_Type_Description], 
	[Template_File_Path], 
	[Email_Placeholders], 
	[Email_Subject], 
	[Email_Header_Text], 
	[Email_Footer_Text], 
	[Email_Footer_Image]) 
VALUES (
	13, 
	N'A {term_student_1} is enrolled to a batch', 
	N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/LearnerAddedToBatchNotification.html', 
	N'firstName,lastName,batchName,courseName,programName', 
	N'Your enrollment to {{batchName}} under {{courseName}}', 
	N'<br />You have been enrolled to the batch <b>{{batchName}}</b> under the course <b>{{courseName}}</b><br /><br />', 
	N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', 
	N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO 