

Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.passwordComplexityRules',JSON_QUERY('[]')) Where Setting_Id = 41
GO
---- End of Script 1



IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'in-oa')
BEGIN
	PRINT N'Adding ଓଡିଆ Odia as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('in-oa', N'ଓଡିଆ Odia')
END
ELSE
	PRINT N'ଓଡିଆ Odia ALREADY ADDED as a language on Disprz'

GO
---- End of Script 2
