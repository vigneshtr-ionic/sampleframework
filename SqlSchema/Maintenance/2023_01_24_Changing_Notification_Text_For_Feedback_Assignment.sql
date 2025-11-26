UPDATE Constants_Notification_Types 
SET Notification_Text = 'You have been nominated to provide manager-level feedback- <b>{0}</b> for {1}' 
WHERE Notification_Type_Id = 44 AND Notification_Type_Name ='ASSIGN_MANAGER_LEVEL_EVALUATION'

UPDATE Constants_Notification_Types 
SET Notification_Text = 'You have been nominated to provide peer-level feedback- <b>{0}</b> for {1}' 
WHERE Notification_Type_Id = 45 AND Notification_Type_Name ='ASSIGN_PEER_LEVEL_EVALUATION'

UPDATE Constants_Notification_Types 
SET Notification_Text = 'You have been nominated to provide reportee-level feedback- <b>{0}</b> for {1}'
WHERE Notification_Type_Id = 46 AND Notification_Type_Name ='ASSIGN_REPORTEE_EVALUATION'

UPDATE Constants_Notification_Types 
SET Notification_Text = 'You have been nominated to provide self-feedback- <b>{0}</b>'
WHERE Notification_Type_Id = 47 AND Notification_Type_Name = 'ASSIGN_SELF_EVALUATION'

GO
