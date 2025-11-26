IF OBJECT_ID ('Constants_Language', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Constants_Language](
		[Disprz_Language_Code] [nvarchar](10) NOT NULL,
		[Language_Name] [nvarchar](50) NOT NULL,
	 CONSTRAINT [PK_Constants_Language] PRIMARY KEY CLUSTERED 
	(
		[Disprz_Language_Code] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]
END

IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'ar')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'ar', N'Arabic (العربية)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'bh-ind')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'bh-ind', N'Bahasa Indonesia')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'br')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'br', N'Burmese (မြန်မာ)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'ch')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'ch', N'Chinese (简体中文版)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'de')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'de', N'German')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'en')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'en', N'English')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'es', N'Spanish')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-ben')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-ben', N'Bengali (বাংলা)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-gj')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-gj', N'Gujarathi (ગુજારાથી)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-hi')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-hi', N'Hindi (हिंदी)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-ka')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-ka', N'Kannada (ಕನ್ನಡ)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-mal')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-mal', N'Malayalam (മലയാളം)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-mr')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-mr', N'Marathi (मराठी)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-tel')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-tel', N'Telugu (తెలుగు)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-tl')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-tl', N'Tamil (தமிழ்)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'jp')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'jp', N'Japenese (日本人)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'pt')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'pt', N'Português')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'th')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'th', N'Thai (ไทย)')
END
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'fr')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'fr', N'French')
END