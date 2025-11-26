DECLARE @isRolebasedSkillExist BIT = 0;

SET @isRolebasedSkillExist = (
    SELECT TOP 1
        Skill_Users_Mapping.Skill_Id
    FROM 
        Skill_Users_Mapping
    WHERE 
        User_Id = @userId
        AND User_Context_Id = 2
        AND Skill_Users_Mapping.Is_User_Self_Enrolled = 0
);

SELECT ISNULL(@isRolebasedSkillExist, CAST(0 AS BIT));
