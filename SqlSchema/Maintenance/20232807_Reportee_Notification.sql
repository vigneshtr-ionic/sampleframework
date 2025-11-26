SET IDENTITY_INSERT Constants_Notification_Types ON
GO

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 76 AND Notification_Type_Name ='REPORTEE_ENROLLED_UNDER_MANAGER' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(76, 'REPORTEE_ENROLLED_UNDER_MANAGER', N'New Reportees  enrolled under you on {0}',null,null,0,'Reportees have been enrolled under a manager')
END

SET IDENTITY_INSERT Constants_Notification_Types OFF
GO