IF NOT EXISTS (Select Email_Type_Id from Constants_Email_Types where Email_Type_Id = 88)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
	88,
	'A reminder has been triggered for un-used accounts',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
	'firstName,lastName,activeUserCount,userName,clientAndroidAppUrl,firstTimePasswordResetLink',
	'You don''t want to miss learning!',
	'Dear {{firstName}} {{lastName}} <br/><br/>We noticed that you haven''t logged into Disprz until now. There are presently {{activeUserCount}} active users who are using the platform for their learning. The platform has several new features that will help you maximise learning and connect you with your team and leadership. Don''t miss out the fun in learning! And get noticed by updating your profile picture by clicking on your name displayed on the top bar at any time!<br/><br/>Your User ID on Disprz : <b>{{userName}}</b><br/><br/>As a first step, please set up a password for yourself by accessing <a href="{{firstTimePasswordResetLink}}">this link</a>.<br/><br/>The link will expire in 24 hours and can be used only once.<br/><br/>The mobile app for Disprz can be download from Google Play <a href="{{clientAndroidAppUrl}}">here</a>.',
	'Happy learning and collaboration with Disprz!<br/><br/>The Disprz Team',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{"category":"General","categoryOrder":1}',
	NULL
	)
END
GO