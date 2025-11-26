CREATE OR ALTER PROCEDURE BulkBatchImport
    @batchDetails VARCHAR(MAX),
    @userId INT
AS
BEGIN
    DROP TABLE IF EXISTS #TempTable;

    CREATE TABLE #TempTable
    (
        batchId INT,
        moduleId INT,
        sessionDetails NVARCHAR(MAX)
    );

    BEGIN TRAN [Trans1];

    BEGIN TRY
        MERGE Module_Batches AS MB
        USING (
            SELECT * FROM OPENJSON(@batchDetails)
            WITH (
                Batch_Id INT,
                Module_Id INT,
                Created_By NVARCHAR(MAX),
                Batch_Start_Date DATETIME,
                Batch_End_Date DATETIME,
                Batch_Name NVARCHAR(MAX),
                Batch_Status INT,
                Batch_MetaData NVARCHAR(MAX),
                Session_Details NVARCHAR(MAX)
            )
        ) AS INPUT
        ON (MB.Batch_Id = INPUT.Batch_Id)
        WHEN NOT MATCHED THEN
            INSERT (
                Module_Id,
                Updated_On,
                Created_By,
                Created_On,
                Batch_Start_Date,
                Batch_End_Date,
                Batch_Name,
                Batch_Status,
                Batch_MetaData
            )
            VALUES (
                INPUT.Module_Id,
                GETUTCDATE(),
                INPUT.Created_By,
                GETUTCDATE(),
                INPUT.Batch_Start_Date,
                INPUT.Batch_End_Date,
                INPUT.Batch_Name,
                INPUT.Batch_Status,
                INPUT.Batch_MetaData
            )
        OUTPUT INSERTED.Batch_Id, INSERTED.Module_Id, INPUT.Session_Details
        INTO #TempTable;

        IF ((SELECT COUNT(1) FROM #TempTable WHERE sessionDetails IS NOT NULL AND sessionDetails <> '') > 0)
        BEGIN
            INSERT INTO Batch_Sessions (
                Module_Id,
                Session_Name,
                Session_Start_Date,
                Session_End_Date,
                Updated_On,
                Batch_id,
                Session_metadata,
                Created_By
            )
            SELECT
                sessionTable.moduleId,
                sessionName,
                sessionStartDate,
                sessionEndDate,
                GETUTCDATE(),
                batchId,
                sessionMetaData,
                @userId
            FROM #TempTable
            CROSS APPLY (
                SELECT
                    moduleId,
                    sessionName,
                    sessionStartDate,
                    sessionEndDate,
                    sessionMetaData
                FROM OPENJSON(sessionDetails)
                WITH (
                    moduleId INT '$.moduleId',
                    sessionName NVARCHAR(MAX) '$.sessionName',
                    sessionStartDate DATETIME '$.sessionStartDate',
                    sessionEndDate DATETIME '$.sessionEndDate',
                    sessionMetaData NVARCHAR(MAX) '$.iltBatchSessionMeta'
                )
            ) AS sessionTable;
        END

        COMMIT TRANSACTION [Trans1];
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION [Trans1];
    END CATCH

    SELECT batchId FROM #TempTable;
END
GO