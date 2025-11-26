IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'bh-my')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'bh-my', N'Bahasa Malaysia')
END
GO