Alter table Batch_sessions drop constraint FK_Module_Sessions_Users

Alter table Batch_Sessions  drop   column Instructor_user_id;

Alter table Batch_Sessions_Deleted drop column Instructor_user_id;