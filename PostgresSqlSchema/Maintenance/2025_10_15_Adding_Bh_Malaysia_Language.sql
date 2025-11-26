DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'bh-msa') THEN
        RAISE NOTICE 'Bahasa Malaysia as a new language ADDED on Disprz';
        INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) 
        VALUES ('bh-msa', 'Bahasa Malaysia');
    ELSE
        RAISE NOTICE 'Bahasa Malaysia ALREADY ADDED as a language on Disprz';
    END IF;
END $$;
