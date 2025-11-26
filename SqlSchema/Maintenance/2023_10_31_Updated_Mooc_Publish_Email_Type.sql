UPDATE Constants_Email_Types
SET
    Email_Header_Text = 'Dear {{learnerName}},<br/><br/>Please note that a <b>{{moocCourseProviderName}}</b> module titled <b>''{{selfpacedModuleName}}''</b> has been assigned to you by {{addedBy}}, under your {{courseTypeName}} <b>{{skillName}}</b>.',
    Email_Placeholders = 'skillName,learnerName,selfpacedModuleName,courseTypeName,dueDate,moduleDescription,moocCourseProviderName,addedBy'
WHERE
    Email_Type_Id = 51;
GO

