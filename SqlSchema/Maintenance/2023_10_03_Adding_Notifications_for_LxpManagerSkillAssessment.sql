SET IDENTITY_INSERT Constants_Notification_Types ON
GO

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 84 AND Notification_Type_Name ='LXP_SKILL_ASSESSMENT_MANAGER_REQUEST' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(84,'LXP_SKILL_ASSESSMENT_MANAGER_REQUEST',N'Your reportee {0} requested for manager assessment. Click Here to start the assessment.',null,null,0,'Reportee sends request to manager.')
END

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 85 AND Notification_Type_Name ='LXP_SKILL_ASSESSMENT_MANAGER_COMPLETED' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(85,'LXP_SKILL_ASSESSMENT_MANAGER_COMPLETED',N'Your manager has completed your assessment. Please check your skills for updated ratings.',null,null,0,'Reportee gets notification when manager completes skill assessment.')
END

SET IDENTITY_INSERT Constants_Notification_Types OFF
GO