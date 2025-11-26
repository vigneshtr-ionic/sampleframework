WITH tbl_skill_ids AS (
    SELECT
        value AS skillId
    FROM
        string_split(@skillIds, ',')
SELECT 
    Skill_ID, 
    User_Id, 
    User_Context_Id 
FROM 
    Skill_Users_Mapping
    JOIN tbl_skill_ids ON Skill_Users_Mapping.Skill_Id = tbl_skill_ids.skillId
    WHERE User_Id = @userId AND User_Context_Id = @userContextId;
