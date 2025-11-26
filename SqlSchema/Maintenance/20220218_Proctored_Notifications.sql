IF NOT EXISTS(SELECT *
              FROM Constants_Notification_Types
              WHERE Notification_Type_Id = 59)
    BEGIN
        SET IDENTITY_INSERT Constants_Notification_Types ON
        INSERT INTO Constants_Notification_Types
            (Notification_Type_Id, Notification_Type_Name, Notification_Text)
        VALUES (59, 'PROCTORED_IDENTITY_VERIFICATION_STATUS_PENDING_CAPTURE',
                'Proctored assessments require a facial identity reference photograph. Click here now to take your photograph and submit for approval.');
        SET IDENTITY_INSERT Constants_Notification_Types OFF
    END
GO
IF NOT EXISTS(SELECT *
              FROM Constants_Notification_Types
              WHERE Notification_Type_Id = 60)
    BEGIN
        SET IDENTITY_INSERT Constants_Notification_Types ON
        INSERT INTO Constants_Notification_Types
            (Notification_Type_Id, Notification_Type_Name, Notification_Text)
        VALUES (60, 'PROCTORED_IDENTITY_VERIFICATION_STATUS_REJECTED',
                'Your administrator requires you to re-take a facial image identification process on your profile page. Reason for rejection: {0}');
        SET IDENTITY_INSERT Constants_Notification_Types OFF
    END
GO
IF NOT EXISTS(SELECT *
              FROM Constants_Notification_Types
              WHERE Notification_Type_Id = 61)
    BEGIN
        SET IDENTITY_INSERT Constants_Notification_Types ON
        INSERT INTO Constants_Notification_Types
            (Notification_Type_Id, Notification_Type_Name, Notification_Text)
        VALUES (61, 'PROCTORED_IDENTITY_VERIFICATION_STATUS_UPDATE_REQUESTED',
                'Your administrator requires you to re-take the facial image identification process on your profile page to update the records.');
        SET IDENTITY_INSERT Constants_Notification_Types OFF
    END
GO
IF NOT EXISTS(SELECT *
              FROM Constants_Notification_Types
              WHERE Notification_Type_Id = 62)
    BEGIN
        SET IDENTITY_INSERT Constants_Notification_Types ON
        INSERT INTO Constants_Notification_Types
        (Notification_Type_Id, Notification_Type_Name, Notification_Text)
        VALUES (62, 'PROCTORED_IDENTITY_VERIFICATION_STATUS_APPROVED',
                'Your administrator has approved your facial identification image. You are all set to take up proctored assessments now!');
        SET IDENTITY_INSERT Constants_Notification_Types OFF
    END
GO