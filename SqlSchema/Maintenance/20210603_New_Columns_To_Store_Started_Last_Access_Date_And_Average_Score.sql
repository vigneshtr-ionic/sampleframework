IF COL_LENGTH('Module_Audiences', 'Started_On') IS NULL
BEGIN
ALTER TABLE Module_Audiences
ADD Started_On DATETIME
END
GO

IF COL_LENGTH('Module_Audiences_DELETED', 'Started_On') IS NULL
BEGIN
ALTER TABLE Module_Audiences_DELETED
ADD Started_On DATETIME 
END
GO

IF COL_LENGTH('Module_Audiences', 'Last_Accessed_On') IS NULL
BEGIN
ALTER TABLE Module_Audiences
ADD Last_Accessed_On DATETIME 
END
GO

IF COL_LENGTH('Module_Audiences_DELETED', 'Last_Accessed_On') IS NULL
BEGIN
ALTER TABLE Module_Audiences_DELETED
ADD Last_Accessed_On DATETIME 
END
GO

IF COL_LENGTH('Module_Audiences', 'Average_Score') IS NULL
BEGIN
ALTER TABLE Module_Audiences
ADD Average_Score DECIMAL(18,2)
END
GO

IF COL_LENGTH('Module_Audiences_DELETED', 'Average_Score') IS NULL
BEGIN
ALTER TABLE Module_Audiences_DELETED
ADD Average_Score DECIMAL(18,2)
END
GO


IF COL_LENGTH('Module_Audiences_Archive', 'Started_On') IS NULL
BEGIN
ALTER TABLE Module_Audiences_Archive
ADD Started_On DATETIME 
END
GO

IF COL_LENGTH('Module_Audiences_Archive', 'Last_Accessed_On') IS NULL
BEGIN
ALTER TABLE Module_Audiences_Archive
ADD Last_Accessed_On DATETIME 
END
GO

IF COL_LENGTH('Module_Audiences_Archive', 'Average_Score') IS NULL
BEGIN
ALTER TABLE Module_Audiences_Archive
ADD Average_Score DECIMAL(18,2)
END
GO