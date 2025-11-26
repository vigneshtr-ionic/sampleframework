DROP TABLE IF EXISTS tblParams;
DROP TABLE IF EXISTS tblModuleBatches;
DROP TABLE IF EXISTS tblmoduleIds;

CREATE TEMP TABLE tblParams AS
    SELECT
        @fetchCount AS fetchCount,
        @skipCount AS skipCount,
        @trainerId AS trainerId;

CREATE TEMP TABLE tblmoduleIds AS
    SELECT value::INT AS moduleId
    FROM jsonb_array_elements_text(@moduleIds::jsonb);

DO $$
DECLARE
    v_fetchCount INT;
    v_skipCount INT;
    v_trainerId INT;
    sql_query TEXT;
BEGIN
    SELECT fetchCount, skipCount, trainerId INTO v_fetchCount, v_skipCount, v_trainerId FROM tblParams LIMIT 1;

    sql_query := '
        CREATE TEMP TABLE tblModuleBatches AS
        SELECT DISTINCT
            MB.Batch_Id AS batchId,
            MB.Batch_Status AS batchStatus,
            MB.Batch_Start_Date AS batchStartDate,
            MB.Batch_End_Date AS batchEndDate,
            MB.Module_Id AS moduleId,
            MB.Batch_MetaData AS batchMetaData,
            MB.Batch_Name AS batchName,
            MB.Created_By AS createdBy
        FROM Module_Batches MB
        JOIN tblmoduleIds ON tblmoduleIds.moduleId = MB.Module_Id
        LEFT JOIN Module_Batch_Instructors MBI ON MB.Module_Id = MBI.Module_Id AND MB.Batch_Id = MBI.Batch_Id
        WHERE MBI.Instructor_User_Id = ' || v_trainerId || ' OR MB.Created_By = ' || v_trainerId;

    IF v_fetchCount > 0 THEN
        sql_query := sql_query || ' ORDER BY MB.Batch_Id OFFSET ' || v_skipCount || ' LIMIT ' || v_fetchCount;
    END IF;

    EXECUTE sql_query;
END $$;

SELECT * FROM tblModuleBatches;