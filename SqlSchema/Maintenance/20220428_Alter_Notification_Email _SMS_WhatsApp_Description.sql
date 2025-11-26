IF OBJECT_ID ('Constants_WhatsApp_Notifications', 'U') IS NOT NULL
BEGIN
	
	-- Updating the whatsapp notification description
	UPDATE Constants_Whatsapp_notifications set Notification_Description = N'Welcome Notification  to be sent to users with their login credentials' where WhatsApp_Notification_Id = 1
	UPDATE Constants_Whatsapp_notifications set Notification_Description = N'{term_learner_n} to be notified on {term_selfpaced_module_1} assignment' where WhatsApp_Notification_Id = 2
	UPDATE Constants_Whatsapp_notifications set Notification_Description = N'{term_learner_n} to be reminded on their pending {term_selfpaced_module_n}' where WhatsApp_Notification_Id = 3
	UPDATE Constants_Whatsapp_notifications set Notification_Description = N'User to be intimated of forgotten password on his/her accounts' where WhatsApp_Notification_Id = 4
	UPDATE Constants_Whatsapp_notifications set Notification_Description = N'User to be intimated of password reset link on his/her accounts' where WhatsApp_Notification_Id = 5

END

IF OBJECT_ID ('Constants_SMS_Notifications', 'U') IS NOT NULL
BEGIN
	
	-- Updating the SMS notification description
	UPDATE Constants_SMS_Notifications set Notification_Description = N'Welcome SMS has been sent to users with their login credentials' where SMS_Notification_Id = 1
	UPDATE Constants_SMS_Notifications set Notification_Description = N'{term_learner_n}  to be notified on {term_selfpaced_module_1} assignment' where SMS_Notification_Id = 2
	UPDATE Constants_SMS_Notifications set Notification_Description = N'{term_learner_n}  to be reminded on their pending {term_selfpaced_module_n}' where SMS_Notification_Id = 3
	UPDATE Constants_SMS_Notifications set Notification_Description = N'Presenter to be notified on a scheduled {term_live_module_1}' where SMS_Notification_Id = 4
	UPDATE Constants_SMS_Notifications set Notification_Description = N'{term_learner_1} to be notified on a scheduled {term_live_module_1}' where SMS_Notification_Id = 5
	UPDATE Constants_SMS_Notifications set Notification_Description = N'Presenter to be notified on removing a scheduled {term_live_module_1}' where SMS_Notification_Id = 6
	UPDATE Constants_SMS_Notifications set Notification_Description = N'{term_learner_1} to be notified on removing a scheduled {term_live_module_1}' where SMS_Notification_Id = 7
	UPDATE Constants_SMS_Notifications set Notification_Description = N'Intimation of forgotten User ID on a user account' where SMS_Notification_Id = 8
	UPDATE Constants_SMS_Notifications set Notification_Description = N'Intimation of forgotten password on a user account' where SMS_Notification_Id = 9
	UPDATE Constants_SMS_Notifications set Notification_Description = N'Intimation of password reset link on a user account' where SMS_Notification_Id = 10
	UPDATE Constants_SMS_Notifications set Notification_Description = N'{term_learner_1} to be notified on start of a scheduled {term_live_module_1}' where SMS_Notification_Id = 11
	UPDATE Constants_SMS_Notifications set Notification_Description = N'Notification of OTP for user authentication' where SMS_Notification_Id = 12

END

IF OBJECT_ID ('Constants_Notification_Types', 'U') IS NOT NULL
BEGIN

	-- Updating the platform notification description
	UPDATE Constants_Notification_Types set Notification_Description = NULL where Notification_Type_Id = 1
	UPDATE Constants_Notification_Types set Notification_Description = NULL where Notification_Type_Id = 18
	UPDATE Constants_Notification_Types set Notification_Description = NULL where Notification_Type_Id = 26
	UPDATE Constants_Notification_Types set Notification_Description = NULL where Notification_Type_Id = 48
	UPDATE Constants_Notification_Types set Notification_Description = N'{term_live_module_1} scheduled for a user has just started' where Notification_Type_Id = 16

END

IF OBJECT_ID ('Constants_Email_Types', 'U') IS NOT NULL
BEGIN

	-- Updating the email notification description
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_learner_*} has been invited to a {term_live_module_1}' where Email_Type_Id = 3
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_live_module_1} has been started by a presenter' where Email_Type_Id = 4
	UPDATE Constants_Email_Types set Email_Type_Description = N'New account has been created for the User' where Email_Type_Id = 5
	UPDATE Constants_Email_Types set Email_Type_Description = N'Verification Code for self sign-up has been triggered' where Email_Type_Id = 14
	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been added as a participant to a {term_classroom_module_1}' where Email_Type_Id = 16
	UPDATE Constants_Email_Types set Email_Type_Description = N'User enrollment status on a {term_classroom_module_1} has been changed by a {term_skillmaster_1}' where Email_Type_Id = 17
	UPDATE Constants_Email_Types set Email_Type_Description = N'Request has been triggered by the user for forgotten username for login' where Email_Type_Id = 18
	UPDATE Constants_Email_Types set Email_Type_Description = N'Request has been triggered by the user for forgotten password for login' where Email_Type_Id =19
	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been chosen to present a {term_live_module_1}' where Email_Type_Id = 20
	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been invited to moderate a {term_live_module_1}' where Email_Type_Id = 21

	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been self-enrolled for a {term_classroom_module_1} as a confirmed participant' where Email_Type_Id = 22
	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been self-enrolled for a {term_classroom_module_1} as a waitlisted participant' where Email_Type_Id = 23
	UPDATE Constants_Email_Types set Email_Type_Description = N'Spot has been opened up in an existing {term_classroom_module_1} batch the user has been waitlisted in' where Email_Type_Id = 25
	UPDATE Constants_Email_Types set Email_Type_Description = N'Existing {term_classroom_module_1} batch has been deleted' where Email_Type_Id = 26
	UPDATE Constants_Email_Types set Email_Type_Description = N'Existing {term_classroom_module_1} has been updated' where Email_Type_Id = 27
	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been added as an Instructor for a {term_classroom_module_1}' where Email_Type_Id = 28
	UPDATE Constants_Email_Types set Email_Type_Description = N'Existing {term_classroom_module_1} batch has been updated for Trainer' where Email_Type_Id = 29
	UPDATE Constants_Email_Types set Email_Type_Description = N'Existing {term_classroom_module_1} batch has been deleted for Trainer' where Email_Type_Id = 30
	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been nominated for a future {term_classroom_module_1} batch' where Email_Type_Id = 35
	UPDATE Constants_Email_Types set Email_Type_Description = N'Spot has opened up in a existing {term_classroom_module_1} batch the user has nominated for' where Email_Type_Id = 36

	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_learner_n} has been updated to a {term_live_module_1}' where Email_Type_Id = 37
	UPDATE Constants_Email_Types set Email_Type_Description = N'Existing {term_live_module_1} has been updated for presenter' where Email_Type_Id = 38
	UPDATE Constants_Email_Types set Email_Type_Description = N'Existing {term_live_module_1} has been updated for moderator' where Email_Type_Id = 39
	UPDATE Constants_Email_Types set Email_Type_Description = N'Existing {term_live_module_1} has been cancelled' where Email_Type_Id = 40
	UPDATE Constants_Email_Types set Email_Type_Description = N'Existing {term_live_module_1} has been cancelled for presenter' where Email_Type_Id = 41
	UPDATE Constants_Email_Types set Email_Type_Description = N'Existing {term_live_module_1} has been cancelled for moderator' where Email_Type_Id = 42
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_learner_1} has been removed from a {term_classroom_module_1} batch' where Email_Type_Id = 43
	UPDATE Constants_Email_Types set Email_Type_Description = N'Instructor has been removed from a {term_classroom_module_1} batch' where Email_Type_Id = 44
	UPDATE Constants_Email_Types set Email_Type_Description = N'A {term_selfpaced_module_1} has been reset for a {term_learner_1}' where Email_Type_Id = 46
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_learner_1} has been unenrolled from a {term_selfpaced_module_1}' where Email_Type_Id = 47
	UPDATE Constants_Email_Types set Email_Type_Description = N'Completion reminder has been sent for a {term_selfpaced_module_1}' where Email_Type_Id = 48

	UPDATE Constants_Email_Types set Email_Type_Description = N'Participant, moderator or the presenter has been removed from a {term_live_module_1}' where Email_Type_Id = 53
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_learner_1} has to be notified when a ILT batch has been marked as cancelled' where Email_Type_Id = 54
	UPDATE Constants_Email_Types set Email_Type_Description = N'Trainer has to be notified when an ILT batch has been cancelled' where Email_Type_Id = 55
	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been invited to attend a batch' where Email_Type_Id = 58
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_skillmaster_1} has been invited to evaluate a Subjective Assessment' where Email_Type_Id = 60
	UPDATE Constants_Email_Types set Email_Type_Description = N'Evaluators are to be notified when a {term_learner_1} submits his/her response for a Subjective Assessment' where Email_Type_Id = 61
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_learner_1} has to be notfied when a {term_skillmaster_1} evaluate his/her response to a Subjective Assessment' where Email_Type_Id = 62
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_journey_1} has been updated' where Email_Type_Id = 63
	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been assigned a Manager Evaluation/ Feedback' where Email_Type_Id = 64
	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been assigned a Peer Evaluation/ Feedback' where Email_Type_Id = 65

	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been assigned a Reportee Evaluation/ Feedback' where Email_Type_Id = 66
	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been assigned a Self Evaluation/ Feedback' where Email_Type_Id = 67
	UPDATE Constants_Email_Types set Email_Type_Description = N'User has been assigned a standalone survey' where Email_Type_Id = 68
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_classroom_module_1} has been completed by the user' where Email_Type_Id = 69
	UPDATE Constants_Email_Types set Email_Type_Description = N'Manager Evaluation/Feedback has not been completed by the User' where Email_Type_Id = 70
	UPDATE Constants_Email_Types set Email_Type_Description = N'User ID has been updated for a User' where Email_Type_Id = 75
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_learner_1} has been self enrolled to a {term_selfpaced_module_1}' where Email_Type_Id = 77
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_learner_1} has been invited to view Recording of the {term_live_module_1}' where Email_Type_Id = 78
	UPDATE Constants_Email_Types set Email_Type_Description = N'Quiz Result has been affected by Pass Criteria update' where Email_Type_Id = 82

END