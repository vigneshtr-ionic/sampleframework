
UPDATE Constants_Language SET Language_Name = 'English (UK)' where Disprz_Language_Code = 'en'
IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'en-us')
BEGIN
	PRINT N'Adding English (US) as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('en-us', N'English (US)')
END
ELSE
	PRINT N'English (US) ALREADY ADDED as a language on Disprz'

GO