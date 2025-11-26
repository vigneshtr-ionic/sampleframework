IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'en-in')
BEGIN
	PRINT N'English (India) as a new language ADDED on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('en-in', N'English (India)')
END
ELSE
	PRINT N'English (India) ALREADY ADDED as a language on Disprz'
GO