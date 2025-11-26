UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.journeyCompletion',cast(0 as INT))
WHERE Setting_Id = 18
GO

SET IDENTITY_INSERT Constants_Notification_Types ON
IF NOT EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 74)
BEGIN
    INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES
    (
        74,
        'JOURNEY_COMPLETE',
        'Congratulations! You have successfully completed the {term_journey_1} titled ''{0}''. Click here to see the points you have earned!',
        NULL,
        NULL,
        1,
        'When users complete an Journey'
    )
END
SET IDENTITY_INSERT Constants_Notification_Types OFF
GO

SET IDENTITY_INSERT Constants_Leaderboard_Point_Definitions ON
IF NOT EXISTS(SELECT 1 FROM Constants_Leaderboard_Point_Definitions WHERE Event_Id = 30 AND Category = 'Learning')
BEGIN
    INSERT INTO Constants_Leaderboard_Point_Definitions(Event_Id,Event_Name,Description,Category,Locale_Settings)
    VALUES
    (
        30,
        'journeyCompletion',
        'Completion of a Standard {term_journey_1} by a {term_learner_1}',
        'Learning',
        NULL
    )
END
SET IDENTITY_INSERT Constants_Leaderboard_Point_Definitions OFF
GO

SET IDENTITY_INSERT Constants_Notification_Types ON
IF NOT EXISTS(SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 75)
BEGIN
	INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
	VALUES
	(
		75,
		'JOURNEY_REVOKE_POINTS',
		'One of {term_journey_1}''s leaderboard points have been revoked',
		NULL,
		NULL,
		1,
		'When journey user state becomes Inprogress'
	)
END
SET IDENTITY_INSERT Constants_Notification_Types OFF
GO

IF NOT EXISTS(SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 94)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		94,
		'One of your {term_journey_1}''s leaderboard points have been revoked',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
		'learnerName,journeyName',
		'One of your {{journeyTerminology}}''s leaderboard points have been revoked',
		'Dear {{learnerName}},<br/><br/>Some changes have been made to the content within the Journey, {{journeyName}}, that you had earlier completed. Complete these to win back the revoked points.',
		'<br/><br/>Happy Learning!',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		'{}',
		NULL
	)
END
GO

ALTER TABLE Scorecard_Container_Component DROP CONSTRAINT PK_ScoreCard_Custom_Component_Definitions
GO
ALTER TABLE Scorecard_Container_Component ADD CONSTRAINT PK_ScoreCard_Custom_Component_Definitions PRIMARY KEY (Global_Row_Id)
GO

INSERT INTO Leaderboard_Log(User_Id,Event_Identifier,Event_Date,Event_Entity_Id,Points_Earned,Points_MetaData,Updated_On,Skill_Id)
SELECT User_ID,'onJourneyCompleted',GETUTCDATE(),Journey_Id,0,'',GETUTCDATE(),NULL
FROM Journey_User_Summary
WHERE Is_Complete = 1 AND NOT EXISTS (
		SELECT 1
		FROM Leaderboard_Log
		WHERE Leaderboard_Log.User_Id = Journey_User_Summary.User_Id
		AND Leaderboard_Log.Event_Entity_Id = Journey_User_Summary.Journey_Id
		AND Leaderboard_Log.Event_Identifier = 'onJourneyCompleted'
    )
GO

Update Constants_Email_Types Set Email_Type_Description = 'An element has been unlocked on a Drip {term_journey_1}'
where Email_Type_Id = 92
GO