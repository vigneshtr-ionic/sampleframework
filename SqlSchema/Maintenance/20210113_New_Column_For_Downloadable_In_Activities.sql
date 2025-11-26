IF COL_LENGTH('Activities', 'Is_Downloadable') IS NULL
BEGIN
ALTER TABLE Activities
ADD Is_Downloadable BIT NOT NULL
CONSTRAINT defaultdownload DEFAULT CAST(0 AS BIT)
WITH VALUES
END
GO

IF COL_LENGTH('Activities_DELETED', 'Is_Downloadable') IS NULL
BEGIN
Alter Table Activities_DELETED
Add Is_Downloadable BIT
END
GO

UPDATE Activities SET Is_Downloadable = docDetail.Is_Downloadable
FROM Activities activity JOIN Document_Activity_Details docDetail on activity.Activity_ID = docDetail.Activity_Id
AND activity.Activity_Type_ID IN (1,8)
GO
