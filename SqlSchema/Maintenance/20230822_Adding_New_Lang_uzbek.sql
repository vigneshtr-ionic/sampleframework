IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'uz')
BEGIN
	PRINT N'o''zbek Uzbek as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('uz', N'o''zbek Uzbek')
END
ELSE
	PRINT N'o''zbek Uzbek ALREADY ADDED as a language on Disprz'
GO