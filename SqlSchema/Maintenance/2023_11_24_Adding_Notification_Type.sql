SET IDENTITY_INSERT Constants_Notification_Types ON
GO

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 90 AND Notification_Type_Name ='LEARNER_REPORT_NSFWCONTENT' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(90,'LEARNER_REPORT_NSFWCONTENT',N'{0} has been reported. Please review',null,null,1,'Learner has submitted an appeal regarding a specific course marked as NSFW')
END

SET IDENTITY_INSERT Constants_Notification_Types OFF
GO