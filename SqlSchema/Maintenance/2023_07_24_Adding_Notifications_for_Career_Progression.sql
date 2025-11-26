SET IDENTITY_INSERT Constants_Notification_Types ON
GO
IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 79 AND Notification_Type_Name ='CAREER_PROGRESSION_REQUEST' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(79,'CAREER_PROGRESSION_REQUEST',N'{0} has requested for career-based upskilling for the role "{1}"',null,null,0,'Manager receives a request for career upskilling from their reportee')
END

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 80 AND Notification_Type_Name ='CAREER_PROGRESSION_APPROVAL' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(80,'CAREER_PROGRESSION_APPROVAL',N'Your career-based upskilling request has been approved.',null,null,0,'Learner receives an approval notification for their career upskilling request')
END

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 81 AND Notification_Type_Name ='CAREER_PROGRESSION_REJECTION' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(81,'CAREER_PROGRESSION_REJECTION',N'Your career-based upskilling request has been rejected.	',null,null,0,'Learner receives a rejection notification of their career upskilling request')
END

SET IDENTITY_INSERT Constants_Notification_Types OFF
GO

