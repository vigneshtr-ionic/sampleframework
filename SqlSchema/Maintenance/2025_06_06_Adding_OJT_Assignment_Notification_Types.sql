SET IDENTITY_INSERT Constants_Notification_Types ON
GO
IF NOT EXISTS (SELECT 1 FROM constants_Notification_Types Where Notification_Type_Id = 96 AND Notification_Type_Name ='OJT_ASSIGNMENT_EVALUATEE' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(96,'OJT_ASSIGNMENT_EVALUATEE',N'You’ve been assigned a {term_ojt_1}, ‘<b>{0}</b>’, with {1}. ',null,null,0,'Send notification to Evaluatee when a {term_ojt_1} is assigned to them')
END
IF NOT EXISTS (SELECT 1 FROM constants_Notification_Types Where Notification_Type_Id = 97 AND Notification_Type_Name ='OJT_ASSIGNMENT_EVALUATOR' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(97,'OJT_ASSIGNMENT_EVALUATOR',N'A {term_ojt_1}, ‘<b>{0}</b>’, has been assigned to you with {1}',null,null,0,'Send notification to Evaluator when a {term_ojt_1} is assigned to their evaluatee')
END

IF NOT EXISTS (SELECT 1 FROM constants_Notification_Types Where Notification_Type_Id = 98 AND Notification_Type_Name ='OJT_READY_REATTEMPT_EVALUATEE' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(98,'OJT_READY_REATTEMPT_EVALUATEE',N'You are now eligible to reattempt the {term_ojt_1} ‘<b>{0}</b>’ with {1}',null,null,0,'Send notification to Evaluatee when a {term_ojt_1} is ready for reattempt')
END
IF NOT EXISTS (SELECT 1 FROM constants_Notification_Types Where Notification_Type_Id = 99 AND Notification_Type_Name ='OJT_READY_REATTEMPT_EVALUATOR' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(99,'OJT_READY_REATTEMPT_EVALUATOR',N'{0} is now eligible to reattempt the {term_ojt_1} ‘<b>{1}</b>’ with you',null,null,0,'Send notification to Evaluator when their evaluatee is ready for  {term_ojt_1} reattempt')
END
SET IDENTITY_INSERT Constants_Notification_Types OFF
GO
