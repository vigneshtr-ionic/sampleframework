BEGIN TRANSACTION;

DECLARE @NewBatchId TABLE (Batch_Id INT);
DECLARE @BatchNameRule NVARCHAR(500);

SELECT @BatchNameRule = JSON_VALUE(Setting_Value, '$.classroomModuleConfig.autoBatchNameRule')
FROM Application_Settings
WHERE Setting_Id = 44;

IF @BatchNameRule IS NOT NULL
BEGIN
    DECLARE @Module_Name NVARCHAR(255),
            @Skill_Name NVARCHAR(255),
            @Program_Name NVARCHAR(255),
            @NewBatchName NVARCHAR(500),
            @DD NVARCHAR(2),
            @MM NVARCHAR(2),
            @YYYY NVARCHAR(4);

    SELECT @Module_Name = M.Module_Name,
           @Skill_Name = S.Skill_Name,
           @Program_Name = P.Program_Name
    FROM Modules M
    JOIN Skills S ON M.Skill_ID = S.Skill_ID
    JOIN Programs P ON P.Program_Id = S.Program_Id
    WHERE M.Module_Id = @ModuleId;

    SELECT @DD = FORMAT(DATEADD(MINUTE, @OffsetMin, GETDATE()), 'dd'),
           @MM = FORMAT(GETDATE(), 'MM'),
           @YYYY = FORMAT(GETDATE(), 'yyyy');

    SET @NewBatchName = REPLACE(@BatchNameRule, '{ProgramName}', @Program_Name);
    SET @NewBatchName = REPLACE(@NewBatchName, '{SkillName}', @Skill_Name);
    SET @NewBatchName = REPLACE(@NewBatchName, '{ModuleName}', @Module_Name);
    SET @NewBatchName = REPLACE(@NewBatchName, '{DD}', @DD);
    SET @NewBatchName = REPLACE(@NewBatchName, '{MM}', @MM);
    SET @NewBatchName = REPLACE(@NewBatchName, '{YYYY}', @YYYY);

    SET @NewBatchName = CAST(@NewBatchName AS NVARCHAR(500));

    -- Ensure batch name uniqueness using lock on Module_Batches
    WITH GenerateBatchNamesCTE (Increment) AS (
        SELECT 1
        UNION ALL
        SELECT Increment + 1
        FROM GenerateBatchNamesCTE
        WHERE EXISTS (
            SELECT 1 FROM Module_Batches WITH (UPDLOCK, HOLDLOCK)  -- Lock existing batches
            WHERE Module_Id = @ModuleId
              AND Batch_Name = @NewBatchName + CAST(Increment AS NVARCHAR(10))
        )
    )
    SELECT TOP 1 @BatchName = @NewBatchName + CAST(Increment AS NVARCHAR(10))
    FROM GenerateBatchNamesCTE
    ORDER BY Increment DESC
    OPTION(MAXRECURSION 0);
    --Current we don't have any restriction in no.of batches in the module. So ignoring the max cap for generating the batch name
END

-- Insert batch while ensuring name uniqueness
INSERT INTO Module_Batches (
    Module_Id,
    Updated_On,
    Created_On,
    Created_By,
    Batch_Start_Date,
    Batch_End_Date,
    Batch_Name,
    Batch_Status,
    Batch_MetaData
)
OUTPUT INSERTED.Batch_Id INTO @NewBatchId
VALUES (
    @ModuleId,
    GETUTCDATE(),
    GETUTCDATE(),
    @UserId,
    @BatchStartDate,
    @BatchEndDate,
    @BatchName,
    @BatchStatus,
    @BatchMetaData
);

-- Commit transaction after insert to release lock
COMMIT TRANSACTION;

SELECT Batch_Id FROM @NewBatchId;
