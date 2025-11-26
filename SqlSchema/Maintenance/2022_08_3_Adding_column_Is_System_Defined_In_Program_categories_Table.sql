IF COL_LENGTH('program_categories', 'Is_System_Generated') IS NULL 
BEGIN
    ALTER TABLE program_categories
    ADD Is_System_Generated BIT NOT NULL DEFAULT 0
END
GO