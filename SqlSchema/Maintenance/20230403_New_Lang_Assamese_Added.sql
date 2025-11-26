IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'as')
BEGIN
	PRINT N'Adding অসমীয়া Assamese as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('as', N'অসমীয়া Assamese')
END
ELSE
	PRINT N'অসমীয়া Assamese ALREADY ADDED as a language on Disprz'
GO