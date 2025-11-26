IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'es-us')
BEGIN
	PRINT N'Spanish (US) as a new language ADDED on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('es-us', N'Spanish (US)')
END
ELSE
	PRINT N'Spanish (US) ALREADY ADDED as a language on Disprz'
GO
IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'fr-ca')
BEGIN
	PRINT N'French (CA) as a new language ADDED on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('fr-ca', N'French (CA)')
END
ELSE
	PRINT N'French (CA) ALREADY ADDED as a language on Disprz'
GO
