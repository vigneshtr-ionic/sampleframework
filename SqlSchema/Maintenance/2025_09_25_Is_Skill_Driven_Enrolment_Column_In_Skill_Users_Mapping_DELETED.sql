-- Add column if it doesn't exist
IF COL_LENGTH('Skill_Users_Mapping_DELETED', 'Is_Skill_Driven_Enrolment') IS NULL
BEGIN
    ALTER TABLE Skill_Users_Mapping_DELETED
    ADD Is_Skill_Driven_Enrolment BIT NULL;
END
GO
