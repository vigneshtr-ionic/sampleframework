GO
IF COL_LENGTH('OJT','Clone_Meta_Data') is null
BEGIN
  ALTER TABLE OJT ADD Clone_Meta_Data nvarchar(50)
END
GO
