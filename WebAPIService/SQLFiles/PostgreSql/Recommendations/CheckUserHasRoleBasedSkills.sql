WITH constants AS (
    SELECT 
        2 AS learner
)
SELECT 
    EXISTS (
        SELECT 1
        FROM Skill_Users_Mapping
        WHERE 
            User_Id = @userId
            AND User_Context_Id = (SELECT learner FROM constants)
            AND Skill_Users_Mapping.Is_User_Self_Enrolled = false
		LIMIT 1
    ) AS is_rolebased_skill_exist;