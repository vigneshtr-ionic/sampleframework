update Constants_Email_Types set Email_Placeholders = 'journeyName,journeyDescription,journeyTerminology,modulesTerminology,moduleTerminology,moduleList,skillName,moduleType,skillTerminology,learnerName,isDrip' where Email_Type_Id = 63
Go

update Constants_Notification_Types set Notification_Text = 'Some changes have been made to your {term_journey_1}: ''{0}''. {1}' where Notification_Type_Id = 41
Go