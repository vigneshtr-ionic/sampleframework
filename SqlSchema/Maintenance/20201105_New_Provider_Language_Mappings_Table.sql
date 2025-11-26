IF OBJECT_ID ('Provider_Language_Mappings', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Provider_Language_Mappings](
		[Provider_Name] [nvarchar](50) NOT NULL,
		[Provider_Language_Code] [nvarchar](10) NOT NULL,
		[Disprz_Language_Code] [nvarchar](10) NOT NULL,
	 CONSTRAINT [PK_Provider_Language_Mappings] PRIMARY KEY CLUSTERED 
	(
		[Provider_Language_Code] ASC,
		[Disprz_Language_Code] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]
END

IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'de_DE' and Disprz_Language_Code = 'de')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'de_DE', 'de')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'en_GB' and Disprz_Language_Code = 'en')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'en_GB', 'en')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'en_IN' and Disprz_Language_Code = 'en')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'en_IN', 'en')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'en_US' and Disprz_Language_Code = 'en')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'en_US', 'en')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_CL' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_CL', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_CO' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_CO', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_ES' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_ES', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_LA' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_LA', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_MX' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_MX', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_VE' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_VE', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'ja_JP' and Disprz_Language_Code = 'jp')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'ja_JP', 'jp')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'pt_BR' and Disprz_Language_Code = 'pt')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'pt_BR', 'pt')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'pt_PT' and Disprz_Language_Code = 'pt')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'pt_PT', 'pt')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code  = 'zh_CN' and Disprz_Language_Code = 'ch')
BEGIN    
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'zh_CN', 'ch')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code  = 'fr_FR' and Disprz_Language_Code = 'fr')
BEGIN    
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'fr_FR', 'fr')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code  = 'fr_CA' and Disprz_Language_Code = 'fr')
BEGIN    
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'fr_CA', 'fr')
END