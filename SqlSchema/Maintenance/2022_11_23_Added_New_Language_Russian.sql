IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'ru')
BEGIN
	PRINT N'Adding Russian русский as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('ru', N'Russian русский')
END
ELSE
	PRINT N'Russian русский ALREADY ADDED as a language on Disprz'
GO