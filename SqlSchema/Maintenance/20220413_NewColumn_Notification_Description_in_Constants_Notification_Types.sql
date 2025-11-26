IF COL_LENGTH('Constants_Notification_Types', 'Notification_Description') IS NULL
BEGIN
ALTER TABLE Constants_Notification_Types
ADD Notification_Description NVARCHAR (500) NULL
END

GO

update Constants_Notification_Types set Notification_Description = 'User has been assigned to a {term_skill_short_1}' where Notification_Type_Id = 1
update Constants_Notification_Types set Notification_Description = 'User has been added to a {term_selfpaced_module_1}' where Notification_Type_Id = 2
update Constants_Notification_Types set Notification_Description = '{term_live_module_1} has been scheduled for a User' where Notification_Type_Id = 3
update Constants_Notification_Types set Notification_Description = 'A new {term_buzz_1} post has been addressed to the user' where Notification_Type_Id = 5
update Constants_Notification_Types set Notification_Description = 'Multiple comments have been received on the user''s {term_buzz_1} post' where Notification_Type_Id = 8

update Constants_Notification_Types set Notification_Description = 'A comment has been received on the user''s {term_buzz_1} post' where Notification_Type_Id = 9
update Constants_Notification_Types set Notification_Description = 'User has received one or more replies on his/her comment to a {term_buzz_1} post' where Notification_Type_Id = 12
update Constants_Notification_Types set Notification_Description = 'User has received a reply on his/her comment to a {term_buzz_1} post' where Notification_Type_Id = 13
update Constants_Notification_Types set Notification_Description = '{term_live_module_1} scheduled for a user, has just started' where Notification_Type_Id = 16
update Constants_Notification_Types set Notification_Description = 'User has been invited to a {term_classroom_module_1}' where Notification_Type_Id = 17

update Constants_Notification_Types set Notification_Description = 'Survey is pending for a {term_classroom_module_1}' where Notification_Type_Id = 18
update Constants_Notification_Types set Notification_Description = 'User has been invited as an instructor for a {term_classroom_module_1} ' where Notification_Type_Id = 19
update Constants_Notification_Types set Notification_Description = 'Notification to batch instructor on changes made to a {term_classroom_module_1} batch' where Notification_Type_Id = 20
update Constants_Notification_Types set Notification_Description = 'Notification to batch participants on changes made to the {term_classroom_module_1} batch' where Notification_Type_Id = 21
update Constants_Notification_Types set Notification_Description = 'Notification to instructor on deletion of a {term_classroom_module_1} batch' where Notification_Type_Id = 22

update Constants_Notification_Types set Notification_Description = 'Notification to batch participants on deletion of a {term_classroom_module_1} batch' where Notification_Type_Id = 23
update Constants_Notification_Types set Notification_Description = 'User status on a {term_classroom_module_1} batch has changed' where Notification_Type_Id = 24
update Constants_Notification_Types set Notification_Description = 'Batches are available for enrollment under a {term_classroom_module_1}' where Notification_Type_Id = 25
update Constants_Notification_Types set Notification_Description = 'User has been notified about a {term_classroom_module_1} under a {term_skill_short_1}' where Notification_Type_Id = 26
update Constants_Notification_Types set Notification_Description = 'User has been invited to join a {term_team_1}' where Notification_Type_Id = 27

update Constants_Notification_Types set Notification_Description = 'User has sent a request to join a {term_team_1}' where Notification_Type_Id = 28
update Constants_Notification_Types set Notification_Description = 'User has been added as a member of a {term_team_1}' where Notification_Type_Id = 29
update Constants_Notification_Types set Notification_Description = 'User request to join a {term_team_1} has been rejected' where Notification_Type_Id = 30
update Constants_Notification_Types set Notification_Description = 'User has been assigned to a {term_journey_1}' where Notification_Type_Id = 31
update Constants_Notification_Types set Notification_Description = 'Multiple users (more than 2) have submited reponses for a subjective assessment under a {term_module_1}' where Notification_Type_Id = 32

update Constants_Notification_Types set Notification_Description = 'Two users have submited reponses for a subjective assessment under a {term_module_1}' where Notification_Type_Id = 33
update Constants_Notification_Types set Notification_Description = 'A user has submited his/her response for a subjective assessment under a {term_module_1}' where Notification_Type_Id = 34
update Constants_Notification_Types set Notification_Description = 'User(s) has been invited to nominate themselves to a {term_classroom_module_1}' where Notification_Type_Id = 35
update Constants_Notification_Types set Notification_Description = 'Due date for an assigned {term_module_1} has been modified' where Notification_Type_Id = 36
update Constants_Notification_Types set Notification_Description = 'Learner progress on an assigned {term_module_1} has been reset by the trainer.' where Notification_Type_Id = 37

update Constants_Notification_Types set Notification_Description = 'User has been unenrolled from a {term_module_1}' where Notification_Type_Id = 38
update Constants_Notification_Types set Notification_Description = 'User has been assigned a {term_mooc_module_1}' where Notification_Type_Id = 39
update Constants_Notification_Types set Notification_Description = 'User has been unenrolled from a {term_journey_1} ' where Notification_Type_Id = 40
update Constants_Notification_Types set Notification_Description = '{term_journey_1} of the user has been updated' where Notification_Type_Id = 41
update Constants_Notification_Types set Notification_Description = 'The submission done on a Subjective assessment has been reopened for the user' where Notification_Type_Id = 42

update Constants_Notification_Types set Notification_Description = 'User has been nominated to provide manager level feedback' where Notification_Type_Id = 44
update Constants_Notification_Types set Notification_Description = 'User has been nominated to provide peer level feedback' where Notification_Type_Id = 45
update Constants_Notification_Types set Notification_Description = 'User has been nominated to provide reportee level feedback' where Notification_Type_Id = 46
update Constants_Notification_Types set Notification_Description = 'User has been assigned a self level 360 degree feedback' where Notification_Type_Id = 47
update Constants_Notification_Types set Notification_Description = 'User has been assigned to survey' where Notification_Type_Id = 48

update Constants_Notification_Types set Notification_Description = 'User has been invited to view a recorded {term_live_module_1}' where Notification_Type_Id = 49
update Constants_Notification_Types set Notification_Description = 'Reminder to complete manager level evaluation' where Notification_Type_Id = 50
update Constants_Notification_Types set Notification_Description = 'Reminder for completing reportee evaluation within a due date' where Notification_Type_Id = 51
update Constants_Notification_Types set Notification_Description = 'Reminder for completing reportee evaluation.' where Notification_Type_Id = 52
update Constants_Notification_Types set Notification_Description = 'Reminder for completing stand alone survey' where Notification_Type_Id = 53

update Constants_Notification_Types set Notification_Description = 'User has received a grade on an assignment' where Notification_Type_Id = 54
update Constants_Notification_Types set Notification_Description = 'User has moved up the ranks in a contest.' where Notification_Type_Id = 55
update Constants_Notification_Types set Notification_Description = 'User has moved down the ranks in a contest.' where Notification_Type_Id = 56
update Constants_Notification_Types set Notification_Description = 'User has earned an event based badge in a contest.' where Notification_Type_Id = 57
update Constants_Notification_Types set Notification_Description = 'User''s quiz result has changed because of a change in the pass percentage.' where Notification_Type_Id = 58

update Constants_Notification_Types set Notification_Description = 'User is required to submit a photograph for Proctored Assessment.' where Notification_Type_Id = 59
update Constants_Notification_Types set Notification_Description = 'User''s photograph for Proctored Assessment is rejected and requires resubmission.' where Notification_Type_Id = 60
update Constants_Notification_Types set Notification_Description = 'User is required to update a photograph for Proctored Assessment.' where Notification_Type_Id = 61
update Constants_Notification_Types set Notification_Description = 'User''s photograph for Proctored Assessment is approved.' where Notification_Type_Id = 62

GO
