DECLARE @managerType INT = (SELECT TOP 1 Manager_Type_Id FROM Manager_Type_Definitions);

SELECT TOP 1
    Users.User_Name AS UserName,
    Users.Email AS Email
FROM 
    User_Managers
JOIN Users ON 
    User_Managers.Manager_Id = Users.User_Id
WHERE
    Email IS NOT NULL 
    AND Email <> @emptyEmail
    AND User_Status IN (SELECT VALUE FROM STRING_SPLIT(@allowedStatus, ','))
    AND Manager_Type_Id = @managerType
    AND User_Managers.User_Id = @userId;
