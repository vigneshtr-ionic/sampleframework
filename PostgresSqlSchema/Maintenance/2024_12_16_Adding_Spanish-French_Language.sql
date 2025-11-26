DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'es-us') THEN
        RAISE NOTICE 'Spanish (US) as a new language ADDED on Disprz';
        INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) 
        VALUES ('es-us', 'Spanish (US)');
    ELSE
        RAISE NOTICE 'Spanish (US) ALREADY ADDED as a language on Disprz';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'fr-ca') THEN
        RAISE NOTICE 'French (CA) as a new language ADDED on Disprz';
        INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) 
        VALUES ('fr-ca', 'French (CA)');
    ELSE
        RAISE NOTICE 'French (CA) ALREADY ADDED as a language on Disprz';
    END IF;
END $$;
