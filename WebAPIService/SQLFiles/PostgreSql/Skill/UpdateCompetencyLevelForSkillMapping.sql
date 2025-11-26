UPDATE Skill_Users_Mapping AS skum 
SET 
    Current_Competency_Level = (data->>'competencyLevel')::INT,
    Updated_On = CURRENT_TIMESTAMP
FROM jsonb_array_elements(@usersToUpdateJson::jsonb) AS data
WHERE 
    skum.Skill_ID = (data->>'skillId')::INT
    AND skum.User_Id = (data->>'userId')::INT
    AND skum.User_Context_Id = (data->>'userContext')::INT;