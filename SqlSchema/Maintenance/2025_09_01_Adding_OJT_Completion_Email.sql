DECLARE @emailFooterImage NVARCHAR(MAX) = (SELECT TOP 1 Email_Footer_Image FROM Constants_Email_Types WHERE Email_Footer_Image IS NOT NULL AND Email_Footer_Image <> '')
DECLARE @newEmailTypeId int = 105

IF NOT EXISTS(SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = @newEmailTypeId)
BEGIN
	INSERT INTO Constants_Email_Types
	(
		Email_Type_Id,
		Email_Type_Description,
		Template_File_Path,
		Email_Placeholders,
		Email_Subject,
		Email_Header_Text,
		Email_Footer_Text,
		Email_Footer_Image,
		Configuration_MetaData,
		Locale_Settings
	)
	VALUES
	(
		@newEmailTypeId,
		'{term_ojt_1} Completion',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/OjtCompletionNotification.html',
		'skydiveTerminology,skydiveName,evaluatorName,evaluatorId,learnerName,completionDate,skydiveDescription,trainingObjective,venue,geolocation,startDate,endDate,assignedOn,dueDate,attemptCount,result,totalScore,completionDate',
		'Completion Summary for {{skydiveName}} with {{evaluatorName}}',
		'Dear {{learnerName}},<br /><br />You have completed the {{skydiveTerminology}} - {{skydiveName}}, with {{evaluatorName}} ({{evaluatorId}}) on {{completionDate}}.<br />Below is a quick summary of your performance in the {{skydiveTerminology}}:<br /><br /><hr><br />    <b>{{skydiveTerminology}} details:</b><br /><br />    - {{skydiveTerminology}} Description: {{skydiveDescription}}<br />    - Training Objectives: {{trainingObjective}}<br />    - Venue: {{venue}}<br />    - Geolocation: {{geolocation}}<br /><br /><hr><br />    <b>{{skydiveTerminology}} evaluation details:</b><br /><br />    - Start date: {{startDate}}<br />    - End date: {{endDate}}<br />    - Assigned On: {{assignedOn}}<br />    - Due date: {{dueDate}}<br />    - Attempts: {{attemptCount}}<br />    - Result: {{result}}<br />    - Total Score: {{totalScore}}<br />    - Completed On: {{completionDate}}',
		'Happy Learning!',
		@emailFooterImage,
		'{"managerTypesToCc":[99]}',
		NULL
	)
END


IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = @newEmailTypeId)
BEGIN
INSERT INTO Client_Email_Settings
(
	Email_Type_Id,
	Is_Enabled,
	Email_Subject,
	Email_Header_Text,
	Email_Footer_Text,
	Email_Footer_Image
)
VALUES
(
	@newEmailTypeId,
	0,
	'',
	'',
	'',
	''
)
END
GO