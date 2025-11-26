
IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'nl')
BEGIN
	PRINT N'Adding Nederlands Dutch as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('nl', N'Nederlands Dutch')
END
ELSE
	PRINT N'Nederlands Dutch ALREADY ADDED as a language on Disprz'

GO