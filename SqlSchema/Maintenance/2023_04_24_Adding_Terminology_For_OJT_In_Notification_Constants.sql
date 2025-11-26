UPDATE Constants_Notification_Types 
SET Notification_Description = 'OTP for starting {term_ojt_n}' 
WHERE Notification_Type_Id = 68 AND Notification_Type_Name ='OJT_START'

UPDATE Constants_Notification_Types 
SET Notification_Description = 'OTP for concluding {term_ojt_n}' 
WHERE Notification_Type_Id = 69 AND Notification_Type_Name ='OJT_CONCLUDE'

UPDATE Constants_Notification_Types 
SET Notification_Text = 'You have attended an {term_ojt_1} session and your mentor has updated the details. Click here to view the status.', 
    Notification_Description = 'When users complete an {term_ojt_1}' 
WHERE Notification_Type_Id = 70 AND Notification_Type_Name ='OJT_COMPLETE'

UPDATE Constants_Notification_Types 
SET Notification_Text = 'One or more learners in the {0} {term_journey_1} do not have reporting managers/mentors assigned for {term_ojt_n}. Assign mentors for the {term_ojt_n} from the {term_ojt_1} audience section.', 
    Notification_Description = 'Notification for {term_ojt_1} mentor allocation' 
WHERE Notification_Type_Id = 73 AND Notification_Type_Name ='OJT_MENTOR_ALLOCATION'

UPDATE Constants_Email_Types 
SET Email_Type_Description = 'Assign {term_ojt_1} Mentors for the learners in the {term_journey_1}',
    Email_Subject = 'Assign {{ojtTerminology}} Mentors for the learners in the {{journeyTerminology}}',
	Email_Placeholders = 'learnerName,joureyTerminology,journeyName,OJTList,ojtName,ojtTerminology,ojtsTerminology'
WHERE Email_Type_Id = 93

GO