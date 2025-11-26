IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'pt-br')
BEGIN
	PRINT N'Adding Brazilian Portuguese as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('pt-br', N'Português do Brasil')
END
ELSE
	PRINT N'Brazilian Portuguese ALREADY ADDED as a language on Disprz'
GO
