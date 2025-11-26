IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'sgn-in')
BEGIN
	PRINT N'Indian Sign Language as a new language ADDED on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('sgn-in', N'Indian Sign Language')
END
ELSE
	PRINT N'Indian Sign Language ALREADY ADDED as a language on Disprz'
GO