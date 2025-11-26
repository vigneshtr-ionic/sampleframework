CREATE TABLE #tblUsersToUpdate
(
    userId INT,
    competencyLevel INT,
    skillId INT,
    userContext INT,
    isSkillDrivenEnrolment BIT NULL
);

INSERT INTO #tblUsersToUpdate
SELECT
    userId,
    competencyLevel,
    skillId,
    userContext,
    isSkillDrivenEnrolment
FROM OPENJSON(@usersToUpdateJson)
WITH
(
    userId INT '$.userId',
    competencyLevel INT '$.competencyLevel',
    skillId INT '$.skillId',
    userContext INT '$.userContext',
    isSkillDrivenEnrolment BIT '$.isSkillDrivenEnrolment'
) as a;

UPDATE skum
SET
    skum.Current_Competency_Level = t.competencyLevel,
    skum.Is_Skill_Driven_Enrolment =
        CASE
            WHEN t.isSkillDrivenEnrolment IS NULL THEN skum.Is_Skill_Driven_Enrolment
            WHEN t.isSkillDrivenEnrolment = 1 THEN 1
            WHEN t.isSkillDrivenEnrolment = 0 AND skum.Is_Skill_Driven_Enrolment = 1 THEN 1
            ELSE 0
        END,
    skum.Updated_On = GETUTCDATE()
FROM Skill_Users_Mapping skum
JOIN #tblUsersToUpdate t
    ON skum.Skill_ID = t.skillId
   AND skum.User_Id = t.userId
   AND skum.User_Context_Id = t.userContext;

DROP TABLE #tblUsersToUpdate;
