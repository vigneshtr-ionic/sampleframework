
IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'in-oa')
BEGIN
	PRINT N'Adding ଓଡିଆ Odia as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('in-oa', N'ଓଡିଆ Odia')
END
ELSE
	PRINT N'ଓଡିଆ Odia ALREADY ADDED as a language on Disprz'

GO