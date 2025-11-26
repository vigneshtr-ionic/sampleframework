UPDATE Constants_Email_Types
SET
    Email_Header_Text = 
    CASE
        WHEN Email_Type_Id = 2 THEN 'Dear {{learnerName}},<br/><br/>Please note that a module titled <b>"{{selfpacedModuleName}}"</b> has been assigned to you by {{addedBy}}, under your {{courseTypeName}} <b>{{skillName}}</b>.'
        WHEN Email_Type_Id = 16 THEN 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />You have been added as a {{status}} participant for the classroom module: <b>{{classroomModuleName}}</b> by {{addedBy}} under <b>{{skillName}}</b>.'
        WHEN Email_Type_Id = 22 THEN 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your participation has been confirmed in the classroom module: <b>"{{classroomModuleName}}"</b> by {{addedBy}}.'
        WHEN Email_Type_Id = 23 THEN 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your participation has been waitlisted in the classroom module: <b>"{{classroomModuleName}}"</b> by {{addedBy}}.'
        WHEN Email_Type_Id = 58 THEN 'Dear {{learnerFirstName}} {{learnerLastName}},<br/><br/>You have been invited to attend the batch <b>"{{batchName}}"</b> under the {{moduleTypeName}} <b>"{{classroomModuleName}}"</b> by {{addedBy}}.'
        WHEN Email_Type_Id = 77 THEN 'Dear {{learnerName}},<br/><br/>Thank you for enrolling to the {{moduleTerminology}} <b>"{{selfpacedModuleName}}"</b> by {{addedBy}} under the {{courseTypeName}} <b>{{skillName}}</b>.'
    END,
    Email_Placeholders = 
    CASE
        WHEN Email_Type_Id = 2 THEN 'skillName,learnerName,selfpacedModuleName,courseTypeName,dueDate,moduleDescription,addedBy'
        WHEN Email_Type_Id = 16 THEN 'batchName,learnerFirstName,learnerLastName,skillName,startDateAndTime,endDateAndTime,venue,status,clientTimeZone,classroomModuleName,addedBy'
        WHEN Email_Type_Id = 22 THEN 'learnerFirstName,learnerLastName,batchName,description,startDateAndTime,endDateAndTime,venue,clientTimeZone,classroomModuleName,addedBy'
        WHEN Email_Type_Id = 23 THEN 'learnerFirstName,learnerLastName,batchName,description,startDateAndTime,endDateAndTime,venue,clientTimeZone,classroomModuleName,addedBy'
        WHEN Email_Type_Id = 58 THEN 'learnerFirstName,learnerLastName,classroomModuleName,moduleTypeName,batchName,addedBy'
        WHEN Email_Type_Id = 77 THEN 'skillName,learnerName,selfpacedModuleName,courseTypeName,dueDate,moduleDescription,moduleTerminology,addedBy'
    END
WHERE
    Email_Type_Id IN (2, 16, 22, 23, 58, 77);


GO