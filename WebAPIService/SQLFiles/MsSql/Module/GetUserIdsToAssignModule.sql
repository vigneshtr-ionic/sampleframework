--DECLARE @moduleId INT  
--DECLARE @userIds NVARCHAR(MAX)  
--DECLARE @assignUserToSkillIfNotMapped  
DECLARE @tblUserIds TABLE (User_Id INT) 
DECLARE @tblSkillUserIds TABLE (User_Id INT) 
DECLARE @userIdsToAssign TABLE (User_Id INT)
INSERT INTO
    @tblUserIds
SELECT
    value
FROM
    string_split(@userIds, ',') 

IF @assignUserToSkillIfNotMapped = 0 
BEGIN 
DECLARE @skillId INT = (
        SELECT
            Skill_id
        FROM
            Modules
        WHERE
            module_id = @moduleId
    )
INSERT INTO
    @tblSkillUserIds
SELECT
    USER_ID
FROM
    Skill_Users_Mapping
WHERE
    Skill_ID = @skillId
INSERT INTO
    @userIdsToAssign
SELECT
    U.User_Id
FROM
    @tblUserIds AS U
    LEFT JOIN Module_Audiences AS MA ON U.User_Id = MA.User_Id
    AND MA.Module_ID = @moduleId
    JOIN @tblSkillUserIds AS SU ON U.User_Id = SU.User_Id
WHERE
    MA.User_Id IS NULL
END
ELSE 
BEGIN
INSERT INTO
    @userIdsToAssign
SELECT
    U.User_Id
FROM
    @tblUserIds AS U
    LEFT JOIN Module_Audiences AS MA ON U.User_Id = MA.User_Id
    AND MA.Module_ID = @moduleId
WHERE
    MA.User_Id IS NULL
END
SELECT
    DISTINCT user_id AS userId
FROM
    @userIdsToAssign