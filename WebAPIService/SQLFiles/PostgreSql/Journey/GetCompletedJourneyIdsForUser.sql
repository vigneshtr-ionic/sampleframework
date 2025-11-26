SELECT Journey_Id 
FROM Journey_User_Summary 
WHERE User_Id = @userId 
AND Is_Complete = true;