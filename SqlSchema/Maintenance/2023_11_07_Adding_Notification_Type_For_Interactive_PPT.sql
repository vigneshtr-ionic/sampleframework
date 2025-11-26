SET IDENTITY_INSERT Constants_Notification_Types ON
    IF NOT EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 89)
        BEGIN
            INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
            VALUES
            (
                89,
                'INTERACTIVE_PPT_TO_HTML_CONVERSION_COMPLETED',
                'Your file has been uploaded successfully and is ready to be viewed at {0}. Please click here to view.',
                NULL,
                NULL,
                1,
                'When Interactive PPT to HTML Conversion Complete.'
            )
        END
     SET IDENTITY_INSERT Constants_Notification_Types OFF
GO
