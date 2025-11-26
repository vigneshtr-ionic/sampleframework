CREATE OR ALTER   PROCEDURE [dbo].[UserOTPLimit]
@UserID AS INT
AS
BEGIN
DECLARE @Count AS INT
	select @count = OTP_Count from User_OTP_Logs  where user_id = @UserID and OTP_Date = CONVERT(date,getutcdate())
	if (@Count IS NULL)
	BEGIN
		DELETE FROM User_OTP_Logs WHERE User_Id = @UserID
		INSERT INTO User_OTP_Logs VALUES (@UserID,1,GETUTCDATE())
		SELECT 1
	END
	ELSE
	BEGIN
		UPDATE User_OTP_Logs SET OTP_Count = OTP_Count +1 WHERE User_Id = @UserID and OTP_Date = CONVERT(date,getutcdate())
		SELECT  @count+1
	END
END
GO


