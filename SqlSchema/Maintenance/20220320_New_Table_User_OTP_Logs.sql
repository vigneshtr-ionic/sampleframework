IF OBJECT_ID ('[User_OTP_Logs]', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[User_OTP_Logs](
		[User_Id] [int] NOT NULL,
		[OTP_Count] [int] NOT NULL,
		[OTP_Date] [date] NOT NULL
	) ON [PRIMARY]
END
GO


