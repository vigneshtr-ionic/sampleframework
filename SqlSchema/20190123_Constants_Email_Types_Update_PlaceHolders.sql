Update Constants_Email_Types set Email_Placeholders = 'firstName,lastName,userName' where Email_Type_Id = 18
Go

Update Constants_Email_Types set Email_Placeholders = 'firstName,lastName,passwordResetLink' where Email_Type_Id = 19
Go

Update Constants_Email_Types set Email_Placeholders = 'learnerName,clientWebUrl,UserName,Password',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ReminderEmailTemplateToUserGrid.html' where Email_Type_Id = 32
Go

Update Constants_Email_Types set Email_Placeholders = 'classroomModuleName,moduleTypeName,skillName,learnerFirstName,learnerLastName,description,startDateAndTime,endDateAndTime,venue' where Email_Type_Id = 35
Go

Update Constants_Email_Types set Email_Placeholders = 'classroomModuleUrl,registrationClosingDate,moduleUrl,classroomModuleName,moduleTypeName,skillName,learnerFirstName,learnerLastName,description,startDateAndTime,endDateAndTime,venue' where Email_Type_Id = 36
Go
