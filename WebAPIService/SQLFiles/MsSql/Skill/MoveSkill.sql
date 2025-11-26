DECLARE @currentProgramId INT = (
    SELECT
        Program_Id
    FROM
        SKills
    WHERE
        Skill_Id = @skillId
)
UPDATE
    Skills
SET
    Program_Id = @programId
WHERE
    Skill_id = @skillId
UPDATE
    Programs
SET
    Program_Skills_Count = (
        SELECT
            COUNT(1)
        FROM
            SKILLS
        WHERE
            Program_Id = @currentProgramId
    )
WHERE
    Program_Id = @currentProgramId
UPDATE
    Programs
SET
    Program_Skills_Count = (
        SELECT
            COUNT(1)
        FROM
            SKILLS
        WHERE
            Program_Id = @programId
    )
WHERE
    Program_Id = @programId