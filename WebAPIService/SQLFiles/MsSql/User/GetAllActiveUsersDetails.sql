SELECT 
    User_Id, 
    User_Name, 
    Email, 
    User_Contexts, 
    First_Name, 
    Last_Name, 
    Email, 
    Display_Name, 
    User_Profile_Links, 
    User_Status 
FROM 
    users u
WHERE 
    (
        @excludeInactiveUsers = 1 AND u.User_Status <> @userStatusInactive
    ) 
    OR 
    (
        @excludeInactiveUsers = 0
    );
