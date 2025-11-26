
IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'it')
BEGIN
	PRINT N'Adding Italiano as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('it', N'Italiano')
END
ELSE
	PRINT N'Italiano ALREADY ADDED as a language on Disprz'

GO