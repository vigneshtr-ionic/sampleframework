UPDATE Constants_Email_Types 
SET Email_Header_Text = REPLACE(Email_Header_Text, 'clientWebUrl', 'clientAndroidAppUrl')
WHERE Email_Type_Id = 56
GO