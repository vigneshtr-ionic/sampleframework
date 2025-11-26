UPDATE Constants_Notification_Types 
SET Notification_Description = 'Manager receives a request for career development from their reportee',
Notification_Text = '{0} has requested for career development to the role "{1}"'
WHERE Notification_Type_Id = 79 AND Notification_Type_Name ='CAREER_PROGRESSION_REQUEST'

UPDATE Constants_Notification_Types 
SET Notification_Description = 'Learner receives an approval notification for their career development request' ,
Notification_Text = 'Your career development request has been accepted.'
WHERE Notification_Type_Id = 80 AND Notification_Type_Name ='CAREER_PROGRESSION_APPROVAL'

UPDATE Constants_Notification_Types 
SET Notification_Description = 'Learner receives a rejection notification of their career development request',
Notification_Text = 'Your career development request has been rejected. '
WHERE Notification_Type_Id = 81 AND Notification_Type_Name ='CAREER_PROGRESSION_REJECTION'
GO