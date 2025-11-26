DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 
			1 
        FROM information_schema.columns 
        WHERE table_name = 'skill_users_mapping' 
          AND column_name = 'target_proficiency_level'
    ) THEN
        ALTER TABLE skill_users_mapping 
        ADD COLUMN target_proficiency_level INT;
    END IF;

    IF NOT EXISTS (
        SELECT 1 
        FROM information_schema.columns 
        WHERE table_name = 'skill_users_mapping_deleted' 
          AND column_name = 'target_proficiency_level'
    ) THEN
        ALTER TABLE skill_users_mapping_deleted 
        ADD COLUMN target_proficiency_level INT;
    END IF;
	
END $$;
