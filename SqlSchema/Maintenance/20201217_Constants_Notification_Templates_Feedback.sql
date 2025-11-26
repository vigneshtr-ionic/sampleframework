--Since we are using Notification_Type_Id as an identity in .net to fetch the templates we need to insert the Id 
-- manually for templates so enabled the identity column as ON here
SET IDENTITY_INSERT Constants_Notification_Types ON 
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 44)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(44,'ASSIGN_MANAGER_LEVEL_EVALUATION','You have been nominated to provide manager-level feedback for {0}',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 45)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(45,'ASSIGN_PEER_LEVEL_EVALUATION','You have been nominated to provide peer-level feedback  for {0}',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 46)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(46,'ASSIGN_REPORTEE_EVALUATION','You have been nominated to provide reportee-level feedback for {0}',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 47)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(47,'ASSIGN_SELF_EVALUATION','Please provide your self-level 360 degree feedback',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 48)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(48,'ASSIGN_SURVEY','You have been chosen to respond to the survey "{0}"',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO