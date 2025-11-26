
INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image]) 
VALUES (7, N'The Summary of Live Classes is ready, by the end of the Day', N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/DailyTeacherUsageReport.html', N'emailDate', N'Learntron Daily Management Report - {{emailDate}}', N'<br />Following are the details on today''s platform usage by teachers at your school.<br /><br />', N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO

INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image]) 
VALUES (8, N'The Highlights of {term_course_1} Activity is available for the Week', N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/WeeklyTeacherUsageReport.html', N'emailDate', N'Learntron Weekly Management Report - {{emailDate}}', N'<br />Following are the details of platform usage over the last 7 days, by teachers at your school.<br /><br />', N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO

INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image]) 
VALUES (9, N'Classes are scheduled for {term_teacher_*} for the next day', N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/UpcomingClassesEmailForTeachers.html', N'firstName,lastName,tomorrowDate', N'Your classes for tomorrow - {{tomorrowDate}}', N'Dear {{firstName}} {{lastName}},<br /><br />Below is your list of upcoming classes on your courses for tomorrow on Learntron. <br /><br />', N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO

INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image]) 
VALUES (10, N'Classes are scheduled for {term_student_*} for the next day', N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/UpcomingClassesEmailForStudents.html', N'firstName,lastName,tomorrowDate', N'Your classes for tomorrow - {{tomorrowDate}}', N'Dear {{firstName}} {{lastName}},<br /><br />Below is your list of upcoming classes on your courses for tomorrow on Learntron. <br /><br />', N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO

INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image]) 
VALUES (11, N'A Live Class concludes, with insights on Collaboration activity', N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EndOfClassEmail.html', N'firstName,lastName,lessonName,classStartTime,classEndTime,courseName', N'Class summary for session on {{lessonName}} ({{classStartTime}} - {{classEndTime}})', N'Dear {{firstName}} {{lastName}},<br /><br />There was a live class for the course {{courseName}}, the details of which are produced below:<br /><br />', N'Happy learning and collaboration with Learntron!<br /><br />The Learntron Team', N'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png')
GO

------------------------
-- PREVIEW ISSUE FIX
UPDATE Constants_Email_Types
SET Email_Placeholders = 'userName,firstName,lastName,password'
where Email_Type_Id = 6


---------------

INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (7
           ,'Daily Usage Report - Email Recepients'
           ,''
           ,GETUTCDATE())
GO


INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (8
           ,'Weekly Usage Report - Email Recepients'
           ,''
           ,GETUTCDATE())
GO

INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (9
           ,'End-of-Class Report - Email Recepients'
           ,''
           ,GETUTCDATE())
GO