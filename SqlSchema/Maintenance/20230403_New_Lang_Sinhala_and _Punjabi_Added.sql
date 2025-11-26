IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'si')
BEGIN
	PRINT N'Adding සිංහල Sinhala as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('si', N'සිංහල Sinhala')
END
ELSE
	PRINT N'සිංහල Sinhala ALREADY ADDED as a language on Disprz'
GO

IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'pa')
BEGIN
	PRINT N'Adding ਪੰਜਾਬੀ Punjabi as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('pa', N'ਪੰਜਾਬੀ Punjabi')
END
ELSE
	PRINT N'ਪੰਜਾਬੀ Punjabi ALREADY ADDED as a language on Disprz'
GO