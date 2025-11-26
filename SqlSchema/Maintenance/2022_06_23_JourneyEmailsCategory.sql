UPDATE Constants_Email_Types SET Configuration_MetaData = JSON_MODIFY(JSON_MODIFY(Configuration_MetaData, '$.category', Cast('{term_journey_1}' as nvarchar(max))), '$.categoryOrder', 5)
WHERE Email_Type_Id IN (52,59,63,79,84)
GO

IF NOT EXISTS (Select Email_Type_Id from Constants_Email_Types where Email_Type_Id = 87)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
	87,
	'A learner has self-enrolled to a {term_journey_1}',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/JourneyAssignedNotification.html',
	'trainerName,journeyName,journeyDescription,learnerName,isAllAtOnce,journeyDuration,modulesTerminology,isRigid,moduleTerminology,moduleList,name,skillName,moduleType,skillTerminology,journeyTerminology,journeyUrl',
	'A {{journeyTerminology}} has been assigned to you',
	'Hi {{learnerName}}',
	'Happy Learning!',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{"category":"{term_journey_1}","categoryOrder":5}',
	'{"Email_Type_Description":{"bh-ind":"{term_journey_1} telah ditugaskan ke {term_learner_n}","th":""}}'
	)
END
GO