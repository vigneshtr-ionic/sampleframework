WITH tblUserIds AS (
    SELECT value::INT AS userId
    FROM json_array_elements_text(@learnerIds::json)
)
SELECT
    U.User_Id AS userId,
    COALESCE(U.User_Preferred_Language, 'en') AS userPrefLang 
FROM 
    Users U
JOIN 
    tblUserIds ON U.User_Id = tblUserIds.userId;