
IF NOT EXISTS (
    SELECT 
        1
    FROM sys.computed_columns
    WHERE object_id = OBJECT_ID('dbo.Learner_Activity_Analytics') AND name = 'Ccl_Completion_Status'
)
BEGIN
    ALTER TABLE dbo.Learner_Activity_Analytics
    ADD 
        Ccl_Completion_Status AS 
        (
            CASE 
                WHEN Meta_Data IS NOT NULL AND Meta_Data <> '' AND ISJSON(Meta_Data) > 0 
                    THEN JSON_VALUE(Meta_Data, '$.cmi.completion_status') 
                ELSE NULL 
            END 
        ) PERSISTED
END
GO

IF NOT EXISTS (
    SELECT 
        1
    FROM sys.computed_columns
    WHERE object_id = OBJECT_ID('dbo.Learner_Activity_Analytics') AND name = 'Ccl_Success_Status'
)
BEGIN
    ALTER TABLE dbo.Learner_Activity_Analytics
    ADD 
        Ccl_Success_Status AS 
        (
            CASE 
                WHEN Meta_Data IS NOT NULL AND Meta_Data <> '' AND ISJSON(Meta_Data) > 0 
                    THEN JSON_VALUE(Meta_Data, '$.cmi.success_status') 
                ELSE NULL 
            END 
        ) PERSISTED
END
GO

IF NOT EXISTS (
    SELECT 
        1
    FROM sys.computed_columns
    WHERE object_id = OBJECT_ID('dbo.Learner_Activity_Analytics') AND name = 'Ccl_Is_Meta_Data_Valid'
)
BEGIN
    ALTER TABLE dbo.Learner_Activity_Analytics
    ADD 
        Ccl_Is_Meta_Data_Valid AS 
        (
            CASE 
                WHEN Meta_Data IS NOT NULL AND Meta_Data <> '' AND ISJSON(Meta_Data) > 0
                    THEN 1 
                ELSE 0 
            END
        ) PERSISTED
END
GO

IF EXISTS (
    SELECT 1 
    FROM sys.indexes 
    WHERE object_id = OBJECT_ID('dbo.Learner_Activity_Analytics') 
    AND name = 'NclIndx_Learner_Activity_Analytics_Activity_Id_User_Id'
)
BEGIN 
    DROP INDEX NclIndx_Learner_Activity_Analytics_Activity_Id_User_Id ON Learner_Activity_Analytics;

    CREATE NONCLUSTERED INDEX [NclIndx_Learner_Activity_Analytics_Activity_Id_User_Id]
        ON [dbo].[Learner_Activity_Analytics]([Activity_Id] ASC, [User_Id] ASC)
        INCLUDE([End_Time], [Meta_Data], [Start_Time], [Ccl_Is_Meta_Data_Valid], [Ccl_Completion_Status], [Ccl_Success_Status]);
END
GO
