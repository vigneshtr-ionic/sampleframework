SELECT 
    u.User_id AS userId, 
    COALESCE(u.User_Preferred_Language, 'en') AS userPreferredLanguage
FROM Users u
JOIN (
    SELECT jsonb_array_elements_text(@userIdsJson::jsonb) AS userId
) a ON a.userId::int = u.User_Id;
