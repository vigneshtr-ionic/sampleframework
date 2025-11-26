IF NOT EXISTS (SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 106)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		106,
		'Report hub export ready for download',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ReportHubExportProcessed.html',
		'displayName,date,reportName,reportHubScreenUrl',
		'Your Report is ready!',
		N'Hi <br><br>The following report is ready for download. <br>Report Name: {{reportName}} <br>Requested on: {{date}} <br>Requested by: {{displayName}} <br><br>Visit the report hub to download the report!',
		'Happy Learning!',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		N'{}',
		N'{}'
	)
END
GO


IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = 106)
BEGIN
	INSERT INTO Client_Email_Settings(Email_Type_Id,Is_Enabled,Is_Customized,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Updated_On) 
	VALUES
	(
		106,
		1,
		1,
		null,
		'Your Report is ready!',
		N'Hi <br><br>The following report is ready for download. <br>Report Name: {{reportName}} <br>Requested on: {{date}} <br>Requested by: {{displayName}} <br><br>Visit the report hub to download the report!',
		'Happy Learning!',
		'',
		GETUTCDATE()
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 107)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		107,
		'Report hub export failed',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ReportHubExportProcessed.html',
		'displayName,date,reportName,reportHubScreenUrl',
		'Your Report download failed!',
		N'Hi <br><br>The following report download failed! <br>Report Name: {{reportName}} <br>Requested on: {{date}} <br>Requested by: {{displayName}} <br><br>Visit the Report Hub to initiate download again!',
		'Happy Learning!',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		N'{}',
		N'{}'
	)
END
GO


IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = 107)
BEGIN
	INSERT INTO Client_Email_Settings(Email_Type_Id,Is_Enabled,Is_Customized,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Updated_On) 
	VALUES
	(
		107,
		1,
		1,
		null,
		'Your Report download failed!',
		N'Hi <br><br>The following report download failed! <br>Report Name: {{reportName}} <br>Requested on: {{date}} <br>Requested by: {{displayName}} <br><br>Visit the Report Hub to initiate download again!',
		'Happy Learning!',
		'',
		GETUTCDATE()
	)
END
GO



SET IDENTITY_INSERT Constants_Notification_Types ON
GO

IF NOT EXISTS (SELECT * FROM Constants_Notification_Types Where Notification_Type_Id = 101 AND Notification_Type_Name ='REPORT_HUB_EXPORT_READY_FOR_DOWNLOAD' )
BEGIN
    INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(101,'REPORT_HUB_EXPORT_READY_FOR_DOWNLOAD',N'Your Report ''{0}'' is ready! Click here to visit the Report Hub to download it.',null,null,1,'Report hub export ready for download')
END

IF NOT EXISTS (SELECT * FROM Constants_Notification_Types Where Notification_Type_Id = 102 AND Notification_Type_Name ='REPORT_HUB_EXPORT_FAILED' )
BEGIN
    INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(102,'REPORT_HUB_EXPORT_FAILED', N'Your Report ''{0}'' download failed! Click here to visit the Report Hub to initiate download again.',null,null,1,'Report hub export failed')
END

SET IDENTITY_INSERT Constants_Notification_Types OFF
GO