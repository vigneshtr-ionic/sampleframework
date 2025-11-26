CREATE TEMP TABLE tblCurrentProgram AS (
    SELECT
        Program_Id AS currentProgramId
    FROM
        Skills
    WHERE
        Skill_Id = @skillId
);
-- Update the Skills table
UPDATE Skills
SET
    Program_Id = @programId
WHERE
    Skill_Id = @skillId;

-- Update the Program_Skills_Count for the old Program_Id
UPDATE Programs
SET
    Program_Skills_Count = (
        SELECT COUNT(1)
        FROM Skills
        WHERE Program_Id = (SELECT currentProgramId FROM tblCurrentProgram)
    )
WHERE
    Program_Id = (SELECT currentProgramId FROM tblCurrentProgram);

-- Update the Program_Skills_Count for the new Program_Id
UPDATE Programs
SET
    Program_Skills_Count = (
        SELECT COUNT(1)
        FROM Skills
        WHERE Program_Id = @programId
    )
WHERE
    Program_Id = @programId;