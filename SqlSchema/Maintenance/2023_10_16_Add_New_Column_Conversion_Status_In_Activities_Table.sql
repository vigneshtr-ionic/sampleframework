--Add Conversion_Status Column in the Activities Table if it doesn't exist
IF COL_LENGTH('Activities', 'Conversion_Status') IS NULL
    BEGIN
        ALTER TABLE [Activities]
        ADD [Conversion_Status] INT DEFAULT 1
    END
GO

--Add Conversion_Status Column in the Activities_Deleted Table if it doesn't exist
IF COL_LENGTH('Activities_Deleted', 'Conversion_Status') IS NULL
    BEGIN
        ALTER TABLE [Activities_Deleted]
        ADD [Conversion_Status] INT DEFAULT 1
    END
GO

--Add Conversion_Status Column in the Activities_Archive Table if it doesn't exist
IF COL_LENGTH('Activities_Archive', 'Conversion_Status') IS NULL
    BEGIN
        ALTER TABLE [Activities_Archive]
        ADD [Conversion_Status] INT DEFAULT 1
    END
GO

--Update the Conversion_Status Column to 4(COMPLETED) in the Activities Table If the Activity_Type_Id is 9(INTERACTIVE ACTIVITY) and Is_Valid is 1
BEGIN
    UPDATE [Activities]
    SET [Conversion_Status] = 4
    WHERE [Activity_Type_Id] = 9
    AND [Is_Valid] = 1
END
GO
