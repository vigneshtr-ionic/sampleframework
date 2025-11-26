IF NOT EXISTS (select 1 from Constants_Language where Disprz_Language_Code = 'km')
BEGIN
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) 
	VALUES ('km', N'Khmer (Cambodian)') 
END
GO
