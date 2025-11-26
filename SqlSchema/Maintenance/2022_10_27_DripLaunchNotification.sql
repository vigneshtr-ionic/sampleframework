IF NOT EXISTS(Select Email_Type_Id From Constants_Email_Types where Email_Type_Id = 92)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		92,
		'An element has been assigned on a Drip {term_journey_1}',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/LaunchDripNotification.html',
		'learnerName,isSingleElement,ElementNames,journeyTerminology,journeyName,startDate,endDate,assignedList,upcomingList,isUpcomingExists',
		'An element has been assigned on a Drip {{journeyTerminology}}',
		'Hi {{learnerName}}',
		'In the meantime, ensure that you complete all the pending actions.<br/><br/><b>Happy learning!</b><br/><br/> Administrator<br/><br/>',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
		'{"category":"{term_journey_1}","categoryOrder":5}',
		NULL
	)
END
GO
