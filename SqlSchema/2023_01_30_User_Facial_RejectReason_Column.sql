
IF COL_LENGTH('User_FacialImage', 'Reject_Reason') IS NULL
BEGIN
    ALTER TABLE User_FacialImage
    ADD Reject_Reason nvarchar(1000) NULL

END

GO