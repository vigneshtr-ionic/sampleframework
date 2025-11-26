DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'en-in') THEN
        RAISE NOTICE 'English (India) as a new language ADDED on Disprz';
        INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) 
        VALUES ('en-in', 'English (India)');
    ELSE
        RAISE NOTICE 'English (India) ALREADY ADDED as a language on Disprz';
    END IF;
END $$;
