DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'ojt_pointers' 
                   AND column_name = 'feedback_type') THEN
        ALTER TABLE ojt_pointers 
        ADD COLUMN feedback_type INT NOT NULL DEFAULT 1;
    END IF;
    
    IF EXISTS (SELECT 1 FROM information_schema.columns 
               WHERE table_name = 'ojt_pointers' 
               AND column_name = 'rule_type'
               AND is_nullable = 'NO') THEN
        ALTER TABLE ojt_pointers 
        ALTER COLUMN rule_type DROP NOT NULL;
    END IF;
    
    IF EXISTS (SELECT 1 FROM information_schema.columns 
               WHERE table_name = 'ojt_pointers' 
               AND column_name = 'feedback_type'
               AND column_default IS NOT NULL) THEN
        ALTER TABLE ojt_pointers 
        ALTER COLUMN feedback_type DROP DEFAULT;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'evaluation_responses' 
                   AND column_name = 'feedback') THEN
        ALTER TABLE evaluation_responses 
        ADD COLUMN feedback TEXT NULL;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'evaluation_responses_deleted' 
                   AND column_name = 'feedback') THEN
        ALTER TABLE Evaluation_Responses_deleted 
        ADD COLUMN feedback TEXT NULL;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'ojt_responses_histories' 
                   AND column_name = 'feedback') THEN
        ALTER TABLE ojt_responses_histories 
        ADD COLUMN feedback TEXT NULL;
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.table_constraints
                   WHERE constraint_name = 'chk_rule_type_required'
                   AND table_name = 'ojt_pointers') THEN
        ALTER TABLE ojt_pointers 
        ADD CONSTRAINT chk_rule_type_required 
        CHECK (feedback_type <> 1 OR (feedback_type = 1 AND rule_type IS NOT NULL));
    END IF;
END $$;