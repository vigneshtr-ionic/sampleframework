DROP TABLE IF EXISTS tblUserIds;
DROP TABLE IF EXISTS tblSkillUserIds;
DROP TABLE IF EXISTS userIdsToAssign;
DROP TABLE IF EXISTS tblParams;

SELECT 
@moduleId AS moduleId,
@userIds AS userIds,
@assignUserToSkillIfNotMapped AS assignUserToSkillIfNotMapped
INTO tblParams;

DO $$
DECLARE
    v_moduleId INT;
    v_userIds TEXT;
    v_assignUserToSkillIfNotMapped BOOLEAN;

BEGIN

    SELECT
        moduleId,
        userIds,
        assignUserToSkillIfNotMapped INTO v_moduleId,
        v_userIds,
        v_assignUserToSkillIfNotMapped
    FROM
        tblParams
    LIMIT
        1;

    CREATE TEMP TABLE tblUserIds (User_Id INT);
    CREATE TEMP TABLE tblSkillUserIds (User_Id INT);
    CREATE TEMP TABLE userIdsToAssign (User_Id INT);

    INSERT INTO tblUserIds (User_Id)
    SELECT value
    FROM string_split(v_userIds, ',');

    IF v_assignUserToSkillIfNotMapped = false THEN

        INSERT INTO tblSkillUserIds (User_Id)
        SELECT User_Id
        FROM Skill_Users_Mapping
        WHERE Skill_ID = (
            SELECT Skill_id
            FROM Modules
            WHERE module_id = v_moduleId
        );

        INSERT INTO userIdsToAssign (User_Id)
        SELECT U.User_Id
        FROM tblUserIds U
        LEFT JOIN Module_Audiences MA ON U.User_Id = MA.User_Id AND MA.Module_ID = v_moduleId
        JOIN tblSkillUserIds SU ON U.User_Id = SU.User_Id
        WHERE MA.User_Id IS NULL;

    ELSE

        INSERT INTO userIdsToAssign (User_Id)
        SELECT U.User_Id
        FROM tblUserIds U
        LEFT JOIN Module_Audiences MA ON U.User_Id = MA.User_Id AND MA.Module_ID = v_moduleId
        WHERE MA.User_Id IS NULL;

    END IF;

END $$;

SELECT DISTINCT User_Id AS userId
FROM userIdsToAssign;