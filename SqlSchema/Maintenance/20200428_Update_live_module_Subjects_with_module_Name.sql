Update Constants_Email_Types set Email_Subject = 'You have been invited for a {{moduleTerminology}} : {{liveModuleName}}' where Email_Type_Id = 3
GO

Update Constants_Email_Types set Email_Subject = 'A {{moduleTerminology}} : {{liveModuleName}} has just started' where Email_Type_Id = 4
GO

Update Constants_Email_Types set Email_Subject = '{{moduleTerminology}} : {{liveModuleName}} has been updated', Email_Placeholders = Email_Placeholders + ',moduleTerminology,liveModuleName' where Email_Type_Id IN (37,38,39)
GO

Update Constants_Email_Types set Email_Subject = '{{moduleTerminology}} : {{liveModuleName}} has been cancelled', Email_Placeholders = Email_Placeholders + ',moduleTerminology,liveModuleName' where Email_Type_Id IN (40,41,42)
GO

Update Constants_Email_Types set Email_Subject = 'You have been removed from the {{moduleTerminology}} : {{liveModuleName}}', Email_Placeholders = Email_Placeholders + ',moduleTerminology' where Email_Type_Id = 53
GO