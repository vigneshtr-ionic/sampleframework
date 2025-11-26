-- Create Proficiency_Scale table if it doesn't exist
CREATE TABLE IF NOT EXISTS Proficiency_Scale (
    Proficiency_Scale_Code CHAR(3) NOT NULL,
    Proficiency_Scale_Name VARCHAR(150) NOT NULL,
    Is_Active BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (Proficiency_Scale_Code)
);

-- Create Competency_Levels_Master table if it doesn't exist
CREATE TABLE IF NOT EXISTS Competency_Levels_Master (
    Proficiency_Scale_Code CHAR(3) NOT NULL,
    Level_Number INTEGER NOT NULL,
    Level_Name VARCHAR(150) NOT NULL,
    Level_Description TEXT NOT NULL,
    Min_Score DECIMAL(5,2) NOT NULL,
    PRIMARY KEY (Proficiency_Scale_Code, Level_Number)
);

-- Add foreign key if it doesn't exist for Competency_Levels_Master
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_competency_l_m_proficiency_scale'
    ) THEN
        ALTER TABLE Competency_Levels_Master
        ADD CONSTRAINT fk_competency_l_m_proficiency_scale
        FOREIGN KEY (Proficiency_Scale_Code)
        REFERENCES Proficiency_Scale (Proficiency_Scale_Code);
    END IF;
END $$;

-- Add column Proficiency_Scale_Code to Skills if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_name = 'skills'
          AND column_name = 'proficiency_scale_code'
    ) THEN
        ALTER TABLE Skills
        ADD COLUMN Proficiency_Scale_Code CHAR(3);
    END IF;
END $$;

-- Add column Proficiency_Scale_Code to Skills_DELETED if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_name = 'skills_deleted'
          AND column_name = 'proficiency_scale_code'
    ) THEN
        ALTER TABLE Skills_DELETED
        ADD COLUMN Proficiency_Scale_Code CHAR(3);
    END IF;
END $$;

-- Add foreign key to Skills if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_skills_proficiency_scale'
    ) THEN
        ALTER TABLE Skills
        ADD CONSTRAINT fk_skills_proficiency_scale
        FOREIGN KEY (Proficiency_Scale_Code)
        REFERENCES Proficiency_Scale (Proficiency_Scale_Code);
    END IF;
END $$;

-- Add foreign key to Skills_DELETED if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_skills_deleted_proficiency_scale'
    ) THEN
        ALTER TABLE Skills_DELETED
        ADD CONSTRAINT fk_skills_deleted_proficiency_scale
        FOREIGN KEY (Proficiency_Scale_Code)
        REFERENCES Proficiency_Scale (Proficiency_Scale_Code);
    END IF;
END $$;
