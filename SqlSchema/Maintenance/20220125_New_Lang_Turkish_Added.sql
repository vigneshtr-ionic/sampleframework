
IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'tr')
BEGIN
	PRINT N'Adding Türkçe Turkish as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('tr', N'Türkçe Turkish')
END
ELSE
	PRINT N'Türkçe Turkish ALREADY ADDED as a language on Disprz'

GO