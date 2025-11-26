IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'bh-msa')
BEGIN
	PRINT N'Bahasa Malaysia as a new language ADDED on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('bh-msa', N'Bahasa Malaysia')
END
ELSE
	PRINT N'Bahasa Malaysia ALREADY ADDED as a language on Disprz'
GO