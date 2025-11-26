-- Adding new table Proficiency_Scale
IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES 
                WHERE TABLE_SCHEMA = 'dbo' 
                AND TABLE_NAME = 'Proficiency_Scale' 
              )
BEGIN 
CREATE TABLE Proficiency_Scale (
    Proficiency_Scale_Code CHAR(3) NOT NULL,
    Proficiency_Scale_Name NVARCHAR(150) NOT NULL,
    Is_Active BIT NOT NULL DEFAULT 0,
    PRIMARY KEY (Proficiency_Scale_Code)
);

END;

IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES 
                WHERE TABLE_SCHEMA = 'dbo' 
                AND TABLE_NAME = 'Competency_Levels_Master' 
              )
BEGIN 
CREATE TABLE Competency_Levels_Master(
    Proficiency_Scale_Code CHAR(3) NOT NULL,
    Level_Number INT NOT NULL,
    Level_Name NVARCHAR(150) NOT NULL,
    Level_Description NVARCHAR(MAX) NOT NULL,
    Min_Score DECIMAL(5,2) NOT NULL,
    PRIMARY KEY (Proficiency_Scale_Code,Level_Number)
);

END;
    -- Adding the foreign key constraint for Competency_Levels_Master Table
IF NOT EXISTS (
    SELECT 1 
    FROM sys.foreign_keys
    WHERE name = 'FK_Competency_L_M_Proficiency_Scale'
      AND parent_object_id = OBJECT_ID('dbo.Competency_Levels_Master')
)
BEGIN

    ALTER TABLE [dbo].[Competency_Levels_Master]
    ADD CONSTRAINT FK_Competency_L_M_Proficiency_Scale
    FOREIGN KEY (Proficiency_Scale_Code)
    REFERENCES [dbo].[Proficiency_Scale] (Proficiency_Scale_Code);
END;

-- Altering the skills table to add the column
IF NOT EXISTS (SELECT 1 from INFORMATION_SCHEMA.COLUMNS
                WHERE TABLE_SCHEMA = 'dbo'
                AND TABLE_NAME= 'Skills'
                AND COLUMN_NAME = 'Proficiency_Scale_Code'
              )
BEGIN

    ALTER TABLE [dbo].[Skills]
    ADD Proficiency_Scale_Code CHAR(3) NULL;

END
-- Altering the skills deleted table to add the column
IF NOT EXISTS (SELECT 1 from INFORMATION_SCHEMA.COLUMNS
                WHERE TABLE_SCHEMA = 'dbo'
                AND TABLE_NAME= 'Skills_DELETED'
                AND COLUMN_NAME = 'Proficiency_Scale_Code'
              )
BEGIN

    ALTER TABLE [dbo].[Skills_DELETED]
    ADD Proficiency_Scale_Code CHAR(3) NULL;

END
    -- Adding the foreign key constraint for Skills Table
IF NOT EXISTS (
    SELECT 1 
    FROM sys.foreign_keys
    WHERE name = 'FK_Skills_Proficiency_Scale'
      AND parent_object_id = OBJECT_ID('dbo.Skills')
)
BEGIN

    ALTER TABLE [dbo].[Skills]
    ADD CONSTRAINT FK_Skills_Proficiency_Scale
    FOREIGN KEY (Proficiency_Scale_Code)
    REFERENCES [dbo].[Proficiency_Scale] (Proficiency_Scale_Code);
END;
    -- Adding the foreign key constraint for Skills_Deleted Table
IF NOT EXISTS (
    SELECT 1 
    FROM sys.foreign_keys
    WHERE name = 'FK_Skills_Deleted_Proficiency_Scale'
      AND parent_object_id = OBJECT_ID('dbo.Skills_DELETED')
)
BEGIN

    ALTER TABLE [dbo].[Skills_DELETED]
    ADD CONSTRAINT FK_Skills_Deleted_Proficiency_Scale
    FOREIGN KEY (Proficiency_Scale_Code)
    REFERENCES [dbo].[Proficiency_Scale] (Proficiency_Scale_Code);
END;