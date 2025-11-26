IF OBJECT_ID ('Constants_Email_Types', 'U') IS NOT NULL
BEGIN

	-- Updating the email notification description
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_learner_1} has to be notified when a {term_skillmaster_1} evaluate his/her response to a Subjective Assessment' where Email_Type_Id = 62

END

GO

IF OBJECT_ID ('Constants_Notification_Types', 'U') IS NOT NULL
BEGIN

	-- Updating the platform notification description
	UPDATE Constants_Notification_Types set Notification_Description = N'Some changes have been made to your {term_journey_1}' where Notification_Type_Id = 41

END

GO