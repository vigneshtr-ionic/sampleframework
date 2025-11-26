CREATE TABLE #resrictedUsers
(
    User_Id INT
);

INSERT INTO #resrictedUsers
SELECT User_Id
FROM GetAllowedUserIdsForAdminAccess(@adminUserId);

IF ((SELECT COUNT(1) FROM #resrictedUsers) = 0)
BEGIN
    INSERT INTO #resrictedUsers
    SELECT DISTINCT User_Id
    FROM Skill_Users_Mapping
    WHERE Skill_ID = @skillId;
END
ELSE
BEGIN
    INSERT INTO #resrictedUsers
    SELECT @adminUserId;
END;

SELECT
    skum.Skill_User_Role_Name AS roleName,
    skum.User_Context_Id AS contextId,
    skum.User_Id AS userId
FROM
    Skill_Users_Mapping skum
JOIN Skills on Skills.Skill_ID = skum.Skill_ID
JOIN Programs ON Programs.Program_Id = Skills.Program_Id
JOIN
    #resrictedUsers ON skum.User_Id = #resrictedUsers.User_Id
WHERE
    skum.Skill_ID = @skillId
GROUP BY
    skum.Skill_User_Role_Name,
    skum.User_Context_Id,
    skum.User_Id;