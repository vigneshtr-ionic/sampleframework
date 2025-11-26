Alter table GradeBooks 
Add Is_Certificate_Published bit NOT NULL Default 0, Certificate_Published_On Datetime
GO

Alter table GradeBooks_DELETED 
Add Is_Certificate_Published bit NOT NULL Default 0, Certificate_Published_On Datetime
GO