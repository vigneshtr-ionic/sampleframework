IF NOT EXISTS (Select * from Constants_Email_Types where Email_Type_Id = 96)
BEGIN 
    Insert Into Constants_Email_Types Values
    (
        96,
        'Your learning request has been declined!',
        'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/ApprovalWorkflowRequestDenied.html',
        'ModuleName,ModuleTerminology,RequestDate',
        'Your learning request has been declined!',
        'Dear {{learnerName}}, <br/><br/>We regret to inform you that your request to enroll in the {{moduleTerminology}} mentioned below has been declined.<br/><br/>',
        'Happy Learning!',
        'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png',
        '{}',
        NULL
    )
End
GO

IF NOT EXISTS (Select * from Constants_Email_Types where Email_Type_Id = 97)
BEGIN 
    Insert Into Constants_Email_Types Values
    (
        97,
        'IMPORTANT: A learner has submitted a request to enroll in the following module.',
        'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/ApprovalWorkflowApproverAction.html',
        'moduleTerminology,entityName,entityType,batchName,requestDate,learnerName,learnerTerminology,sessionDetails,sessionName,startDate,endDate,time,dateOfConsumption',
        'IMPORTANT: A learner has submitted a request to enroll in the following module.',
        '',
        '',
        'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png',
        '{}',
        NULL
    )
End
GO