GO
IF COL_LENGTH('OJT_Attempts','Review_Text') is null
BEGIN
  ALTER TABLE OJT_Attempts ADD Review_Text NVARCHAR(MAX) null
END
GO

GO
IF COL_LENGTH('OJT_Attempts','Pass_Percentage') is null
BEGIN
  ALTER TABLE OJT_Attempts ADD Pass_Percentage DECIMAL null
END
GO

