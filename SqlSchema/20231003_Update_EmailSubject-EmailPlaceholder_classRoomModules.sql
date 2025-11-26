-- Query 1
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Added as Instructor!',
    Email_Placeholders = 'trainerFirstName,trainerLastName,batchName,description,startDateAndTime,endDateAndTime,venue,learnerFirstName,learnerLastName,classroomModuleName'
WHERE Email_Type_Id = 28;
GO

-- Query 2
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Published',
    Email_Placeholders = 'classroomModuleUrl,batchName,moduleTypeName,skillName,learnerFirstName,learnerLastName,classroomModuleName'
WHERE Email_Type_Id = 31;
GO

-- Query 3
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Batch Cancelled',
    Email_Placeholders = 'learnerFirstName,learnerLastName,batchName,description,startDateAndTime,endDateAndTime,venue,classroomModuleName'
WHERE Email_Type_Id = 54;
GO

-- Query 4
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Batch cancelled',
    Email_Placeholders = 'trainerFirstName,trainerLastName,batchName,description,startDateAndTime,endDateAndTime,venue,classroomModuleName'
WHERE Email_Type_Id = 55;
GO

-- Query 5
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Batch removed',
    Email_Placeholders = 'learnerFirstName,learnerLastName,batchName,description,startDateAndTime,endDateAndTime,venue,classroomModuleName'
WHERE Email_Type_Id = 26;
GO

-- Query 6
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Batch removed',
    Email_Placeholders = 'trainerFirstName,trainerLastName,batchName,description,startDateAndTime,endDateAndTime,venue,learnerFirstName,learnerLastName,classroomModuleName'
WHERE Email_Type_Id = 30;
GO

-- Query 7
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Batch updated',
    Email_Placeholders = 'learnerFirstName,learnerLastName,trainerFirstName,trainerLastName,batchName,description,startDateAndTime,endDateAndTime,venue,sessionName,sessionStartDate,classroomModuleName,sessionEndDate,additionalNote'
WHERE Email_Type_Id = 27;
GO

-- Query 8
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Batch updated',
    Email_Placeholders = 'trainerFirstName,trainerLastName,batchName,description,startDateAndTime,endDateAndTime,venue,learnerFirstName,learnerLastName,classroomModuleName'
WHERE Email_Type_Id = 29;
GO


-- Query 9
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Enrolment for {{learnerFirstName}} {{learnerLastName}}',
    Email_Placeholders = 'batchName,learnerFirstName,learnerLastName,skillName,startDateAndTime,endDateAndTime,venue,status,clientTimeZone,classroomModuleName'
WHERE Email_Type_Id = 16;
GO

-- Query 10
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Enrolment status for {{learnerFirstName}} {{learnerLastName}}',
    Email_Placeholders = 'batchName,learnerFirstName,learnerLastName,skillName,description,startDateAndTime,endDateAndTime,venue,fromStatus,toStatus,clientTimeZone,classroomModuleName'
WHERE Email_Type_Id = 17;
GO

-- Query 11
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Participation confirmed!',
    Email_Placeholders = 'learnerFirstName,learnerLastName,batchName,description,startDateAndTime,endDateAndTime,venue,clientTimeZone,classroomModuleName'
WHERE Email_Type_Id = 22;
GO

-- Query 12
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Waitlist confirmation',
    Email_Placeholders = 'learnerFirstName,learnerLastName,batchName,description,startDateAndTime,endDateAndTime,venue,clientTimeZone,classroomModuleName'
WHERE Email_Type_Id = 23;
GO

-- Query 13
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Instructor Removal Notification',
    Email_Placeholders = 'batchName,moduleTypeName,skillName,learnerFirstName,learnerLastName,classroomModuleName'
WHERE Email_Type_Id = 44;
GO

-- Query 14
UPDATE Constants_Email_Types 
SET 
    Email_Subject = '{{batchName}} - Nomination Confirmation',
    Email_Placeholders = 'batchName,moduleTypeName,skillName,learnerFirstName,learnerLastName,description,startDateAndTime,endDateAndTime,venue,classroomModuleName'
WHERE Email_Type_Id = 35;
GO


