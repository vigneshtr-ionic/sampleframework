-- Add column if it doesn't exist
IF COL_LENGTH('Skill_Users_Mapping', 'Is_Skill_Driven_Enrolment') IS NULL
BEGIN
    ALTER TABLE Skill_Users_Mapping
    ADD Is_Skill_Driven_Enrolment BIT NULL;

    -- Add default constraint for future inserts
    ALTER TABLE Skill_Users_Mapping
    ADD CONSTRAINT DF_Skill_Users_Mapping_Is_Skill_Driven_Enrolment DEFAULT 0 FOR Is_Skill_Driven_Enrolment;
END
ELSE
BEGIN
    -- Check if a default constraint exists for the column
    IF NOT EXISTS (
        SELECT 1
        FROM sys.default_constraints dc
        INNER JOIN sys.columns c ON c.default_object_id = dc.object_id
        WHERE dc.parent_object_id = OBJECT_ID('Skill_Users_Mapping')
          AND c.name = 'Is_Skill_Driven_Enrolment'
    )
    BEGIN
        -- Add default constraint if missing
        ALTER TABLE Skill_Users_Mapping
        ADD CONSTRAINT DF_Skill_Users_Mapping_Is_Skill_Driven_Enrolment DEFAULT 0 FOR Is_Skill_Driven_Enrolment;
    END
END
GO
