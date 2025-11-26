SET IDENTITY_INSERT Constants_Notification_Types ON
GO
IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 68 AND Notification_Type_Name ='OJT_START' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(68,'OJT_START',N'Your OTP for starting {0} is {1}',null,null,1,'OTP for starting OJT''s')
END


IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 69 AND Notification_Type_Name ='OJT_CONCLUDE' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(69,'OJT_CONCLUDE', N'Your OTP for concluding {0} is {1}',null,null,1,'OTP for concluding OJT''s')
END

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 70 AND Notification_Type_Name ='OJT_COMPLETE' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(70,'OJT_COMPLETE', N'You have attended an OJT session and your mentor has updated the details. Click here to view the status.',null,null,1,'When users complete an OJT')
END 

SET IDENTITY_INSERT Constants_Notification_Types OFF
GO