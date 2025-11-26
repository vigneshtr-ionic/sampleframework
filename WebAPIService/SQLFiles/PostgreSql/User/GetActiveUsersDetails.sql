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
    u.user_name IN (SELECT json_array_elements_text(@userNames)) OR 
    (Email IN (SELECT json_array_elements_text(@emails)) AND Email <> '')
) AND (
    @excludeInactiveUsers = false OR u.User_Status <> @userStatusInactive
);