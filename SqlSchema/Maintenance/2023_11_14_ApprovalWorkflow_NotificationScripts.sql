SET IDENTITY_INSERT Constants_Notification_Types ON
IF NOT EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 87)
BEGIN
    INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES
    (
        87,
        'APPROVER_REQUEST_NOTIFY',
        'Attention Required: Learning request from {0}.',
        NULL,
        NULL,
        1,
        'Approvers receives a request for approval workflow.'
    )
END
SET IDENTITY_INSERT Constants_Notification_Types OFF
GO

SET IDENTITY_INSERT Constants_Notification_Types ON
IF NOT EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 88)
BEGIN
    INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES
    (
        88,
        'LEARNER_REQUEST_DENIED',
        'Enrollment Request Declined: {0}.',
        NULL,
        NULL,
        1,
        'Learner receives a rejection notification for approval workflow.'
    )
END
SET IDENTITY_INSERT Constants_Notification_Types OFF
GO