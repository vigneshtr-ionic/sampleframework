UPDATE User_Sessions 
SET 
Logout_Time = GETUTCDATE(),
Performed_Logout = @isLoggedOut
WHERE Session_Identifier = @identifier