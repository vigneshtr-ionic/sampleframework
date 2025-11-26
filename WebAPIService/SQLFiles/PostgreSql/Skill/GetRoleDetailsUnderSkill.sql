CREATE TEMP TABLE tblResrictedUsers
(
    User_Id INT
);
CREATE TEMP TABLE tblParams
AS SELECT 
@adminUserId as adminUserId,
@skillId as skillId;

DO $$
DECLARE
	adminUserId INT := (SELECT adminUserId FROM tblParams);
	skillId INT := (SELECT skillId FROM tblParams);
BEGIN    
    INSERT INTO tblResrictedUsers
    SELECT User_Id
    FROM get_allowed_userids_for_admin_access(adminUserId);

    IF (SELECT COUNT(1) FROM tblResrictedUsers) = 0 THEN
        INSERT INTO tblResrictedUsers
        SELECT DISTINCT User_Id
        FROM Skill_Users_Mapping
        WHERE Skill_ID = skillId;
    ELSE
        INSERT INTO tblResrictedUsers
        VALUES (adminUserId);
    END IF;
END $$;

SELECT
    skum.Skill_User_Role_Name AS roleName,
    skum.User_Context_Id AS contextId,
    skum.User_Id AS userId
FROM
    Skill_Users_Mapping skum
JOIN
    tblResrictedUsers ON skum.User_Id = tblResrictedUsers.User_Id
WHERE
    Skill_ID = @skillId
GROUP BY
    skum.Skill_User_Role_Name,
    skum.User_Context_Id,
    skum.User_Id;