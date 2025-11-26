IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'vi')
BEGIN
	PRINT N'Adding Tiếng Việt Vietnamese as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('vi', N'Tiếng Việt Vietnamese')
END
ELSE
	PRINT N'Tiếng Việt Vietnamese ALREADY ADDED as a language on Disprz'
GO