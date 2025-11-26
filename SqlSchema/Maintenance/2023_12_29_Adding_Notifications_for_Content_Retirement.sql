SET IDENTITY_INSERT Constants_Notification_Types ON
GO

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 91 AND Notification_Type_Name ='LEARNER_CONTENT_RETIREMENT_ALERT' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(91,'LEARNER_CONTENT_RETIREMENT_ALERT',N'{0} is retiring in 7 days. Finish learning now!',null,null,0,'Send notification to learner on content retirement.')
END

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 92 AND Notification_Type_Name ='ADMIN_CONTENT_RETIREMENT_ALERT' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(92,'ADMIN_CONTENT_RETIREMENT_ALERT',N'{0} is getting retired. Please review.',null,null,0,'Send notification to admin on content retirement.')
END

SET IDENTITY_INSERT Constants_Notification_Types OFF
GO