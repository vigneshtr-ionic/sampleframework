DELETE FROM User_Sessions 
WHERE User_Id = @userId 
AND Session_Identifier = @sessionIdentifier