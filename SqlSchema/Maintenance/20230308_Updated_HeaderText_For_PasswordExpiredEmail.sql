UPDATE Constants_Email_Types 
SET Email_Header_Text = REPLACE(Email_Header_Text, 'the following link {{passwordResetLink}}', 'it') 
WHERE Email_Type_Id = 90
GO