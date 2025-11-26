GO
IF COL_LENGTH('Document_Activity_Details','Meta_Data') is null
BEGIN
  ALTER TABLE Document_Activity_Details ADD Meta_Data nvarchar(MAX)
END
GO

IF COL_LENGTH('Document_Activity_Details_Deleted','Meta_Data') is null
BEGIN
  ALTER TABLE Document_Activity_Details_Deleted ADD Meta_Data nvarchar(MAX)
END
GO
