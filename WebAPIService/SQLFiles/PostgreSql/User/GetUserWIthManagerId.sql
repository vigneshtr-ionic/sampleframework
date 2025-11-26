SELECT 
u.User_Name AS UserName,
u.Email AS Email
FROM 
User_Managers um
JOIN Users u ON 
um.Manager_Id = u.User_Id
WHERE
u.Email IS NOT NULL 
AND u.Email <> @emptyEmail
AND um.User_Status = ANY(string_to_array(@allowedStatus, ',')::int[])
AND um.Manager_Type_Id = (SELECT Manager_Type_Id  FROM Manager_Type_Definitions LIMIT 1)
AND um.User_Id = @userId
LIMIT 1;