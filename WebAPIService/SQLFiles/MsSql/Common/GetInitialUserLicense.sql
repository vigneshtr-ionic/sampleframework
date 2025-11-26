SELECT top 1 License_Field_Value 
FROM 
Users_Status_Log
WHERE User_Id = @userId AND 
New_User_Status = 2 
ORDER BY Changed_On DESC;