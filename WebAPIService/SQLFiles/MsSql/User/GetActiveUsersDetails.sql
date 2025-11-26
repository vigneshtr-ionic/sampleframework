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
FROM users u
WHERE (
    (u.user_name IN (SELECT value FROM OPENJSON(@userNames))) OR 
    (Email IN (SELECT value FROM OPENJSON(@emails)) AND Email <> @emptyString)
) AND (
    @excludeInactiveUsers = 0 OR u.User_Status <> @userStatusInactive
);