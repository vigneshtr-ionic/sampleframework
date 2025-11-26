DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'ko') THEN
        RAISE NOTICE '한국어 Korean as a new language ADDED on Disprz';
        INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) 
        VALUES ('ko', '한국어 Korean');
    ELSE
        RAISE NOTICE '한국어 Korean ALREADY ADDED as a language on Disprz';
    END IF;
END $$;
