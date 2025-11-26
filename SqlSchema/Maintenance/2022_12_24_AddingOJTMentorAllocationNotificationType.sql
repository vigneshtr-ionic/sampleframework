IF NOT EXISTS (SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 93)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		93,
		'Assign OJT Mentors for the learners in the {{journeyTerminology}}',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/OJTMentorAllocation.html',
		'learnerName,joureyTerminology,journeyName,OJTList,ojtName',
		'Assign OJT Mentors for the learners in the {{journeyTerminology}}',
		'Hi {{learnerName}}',
		'',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		'{"category":"{term_journey_1}","categoryOrder":5}',
		NULL
	)
END
GO

SET IDENTITY_INSERT Constants_Notification_Types ON
IF NOT EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 73)
BEGIN
    INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES
    (
        73,
        'OJT_MENTOR_ALLOCATION',
        'One or more learners in the {0} {term_journey_1} do not have reporting managers/mentors assigned for OJTs. Assign mentors for the OJTs from the OJT audience section.',
        NULL,
        NULL,
        1,
        'Notification for OJT mentor allocation'
    )
END
SET IDENTITY_INSERT Constants_Notification_Types OFF
GO
