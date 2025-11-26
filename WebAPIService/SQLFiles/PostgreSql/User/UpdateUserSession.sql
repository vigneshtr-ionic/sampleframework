UPDATE User_Sessions 
SET 
Logout_Time = CURRENT_TIMESTAMP,
Performed_Logout = @isLoggedOut
WHERE Session_Identifier = @identifier;
