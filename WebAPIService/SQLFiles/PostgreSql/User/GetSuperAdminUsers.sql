WITH tblVariables AS (
    SELECT '3' AS admin,
           1 AS skillMaster
),
user_ids AS (
    SELECT json_array_elements_text(@userIdsJson::json)::int AS user_id
)
SELECT skm.User_Id 
FROM Skill_Users_Mapping skm
JOIN tblVariables ON 1=1
JOIN user_ids ON skm.User_Id = user_ids.user_id
JOIN Users u ON skm.User_Id = u.User_Id AND u.User_Contexts LIKE '%' || tblVariables.admin || '%'
LEFT JOIN Admin_User_Data_Access_Restrictions ar ON u.User_Id = ar.Admin_User_Id
WHERE ar.Admin_User_Id IS NULL 
AND skm.User_Context_Id = tblVariables.skillMaster
AND skm.Skill_ID = @skillId;