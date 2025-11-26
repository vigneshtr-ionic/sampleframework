IF OBJECT_ID('User_FacialImage', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[User_FacialImage]
        (
            [Global_Row_Id]       TIMESTAMP,
            [User_FacialImage_Id] INT IDENTITY (1,1) PRIMARY KEY,
            [User_Id]             INT NOT NULL FOREIGN KEY REFERENCES Users (User_Id),
            [Image_Url]           NVARCHAR(MAX),
            [Verification_Status] INT NOT NULL,
            [Reason]              NVARCHAR(MAX),
            [Approved_On]         DATETIME,
            [Approved_By]         INT,
            [Updated_On]          DATETIME
        )
    END
GO