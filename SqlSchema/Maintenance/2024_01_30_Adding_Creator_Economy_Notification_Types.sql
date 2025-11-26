DECLARE @emailFooterImage NVARCHAR(MAX) = (SELECT TOP 1 Email_Footer_Image FROM Constants_Email_Types WHERE Email_Footer_Image IS NOT NULL AND Email_Footer_Image <> '')
IF NOT EXISTS(SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 98)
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
		98,
		'Follow Creator',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/FollowCreator.html',
		'creatorName,followerName',
		'You Have a New Follower!',
		'Dear {{creatorName}}<br/><br/>Great news! {{followerName}} has now followed you!<br/><br/>Your expertise is drawing attention.<br/><br/>Take the lead to further enrich our learning community by sharing insights and creating valuable learning content.',
		'',
		@emailFooterImage,
		'{}',
		NULL
	)
END
IF NOT EXISTS(SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 99)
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
		99,
		'Creator Content Published',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/CreatorContentPublished.html',
		'creatorName,instanceName,moduleUrl',
		'Congratulations! Your Content Has Been Published.',
		'Dear {{creatorName}}<br/><br/>Great news! Your content is now live on {{instanceName}}. Thanks for sharing your expertise!<br/><br/>Check it out, and feel free to spread the word.',
		'',
		@emailFooterImage,
		'{}',
		NULL
	)
END
IF NOT EXISTS(SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 100)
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
		100,
		'Followed Creator Content Published',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/CreatorContentPublished.html',
		'followerName,creatorName,moduleUrl',
		'New Content Alert!',
		'Dear {{followerName}}<br/><br/>Exciting news! {{creatorName}} has just published new content.<br/><br/>Don''t'' miss out!',
		'',
		@emailFooterImage,
		'{}',
		NULL
	)
END
GO

SET IDENTITY_INSERT Constants_Notification_Types ON
GO
IF NOT EXISTS (SELECT 1 FROM constants_Notification_Types Where Notification_Type_Id = 93 AND Notification_Type_Name ='FOLLOW_CREATOR' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(93,'FOLLOW_CREATOR',N'{0} has now followed you!! Your expertise is turning heads.',null,null,0,'Send notification to content creator when someone follows them')
END
IF NOT EXISTS (SELECT 1 FROM constants_Notification_Types Where Notification_Type_Id = 94 AND Notification_Type_Name ='CREATOR_CONTENT_PUBLISHED' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(94,'CREATOR_CONTENT_PUBLISHED',N'Great news! Your content is now live. Check it out!',null,null,0,'Send notification to creator when their draft content is published')
END
IF NOT EXISTS (SELECT 1 FROM constants_Notification_Types Where Notification_Type_Id = 95 AND Notification_Type_Name ='FOLLOWED_CREATOR_CONTENT_PUBLISHED' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(95,'FOLLOWED_CREATOR_CONTENT_PUBLISHED',N'{0} has just published fresh content!',null,null,0,'Send notification to followers when their followed creator content getting published')
END
SET IDENTITY_INSERT Constants_Notification_Types OFF
GO

IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = 98)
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
	98,
	0,
	'',
	'',
	'',
	''
)
END
IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = 99)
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
	99,
	0,
	'',
	'',
	'',
	''
)
END
IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = 100)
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
	100,
	0,
	'',
	'',
	'',
	''
)
END
GO