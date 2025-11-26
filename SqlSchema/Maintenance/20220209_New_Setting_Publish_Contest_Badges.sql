IF COL_LENGTH('Contests', 'Is_Published') IS NULL
    BEGIN
        ALTER TABLE Contests
            ADD Is_Published BIT NOT NULL DEFAULT 0;
    END
GO

UPDATE Contests
SET Is_Published = 1
WHERE Start_Date < GETUTCDATE()
GO

IF COL_LENGTH('Contests', 'Published_Date') IS NULL
    BEGIN
        ALTER TABLE Contests
            ADD Published_Date DATETIME NULL;
    END
GO

UPDATE C
SET Published_Date = c.Updated_On
FROM Contests C
WHERE Is_Published = 1
  AND Published_Date IS NULL
  AND Start_Date < GETUTCDATE()
GO

ALTER TABLE Contest_Badge_Mapping
    ALTER COLUMN Job_Id UNIQUEIDENTIFIER NULL
GO