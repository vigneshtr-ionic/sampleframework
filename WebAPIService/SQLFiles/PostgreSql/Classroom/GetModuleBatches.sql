DROP TABLE IF EXISTS tblParams;
DROP TABLE IF EXISTS tblModuleBatches;

CREATE TEMP TABLE tblParams AS 
SELECT 
	@moduleIds AS moduleIds,
	@fetchCount AS fetchCount,
	@skipCount AS skipCount;

DO $$
DECLARE
    v_moduleIds TEXT;
    v_fetchCount INT;
    v_skipCount INT;
    sql_query TEXT;
BEGIN
    SELECT moduleIds, fetchCount, skipCount INTO v_moduleIds, v_fetchCount, v_skipCount FROM tblParams;

    sql_query := format('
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
        JOIN (
            SELECT value::INT AS moduleId
            FROM jsonb_array_elements_text(%L::jsonb)
        ) tblmoduleId ON tblmoduleId.moduleId = MB.Module_Id
        LEFT JOIN Module_Batch_Instructors MBI ON MB.Module_Id = MBI.Module_Id AND MB.Batch_Id = MBI.Batch_Id
    ', v_moduleIds);

    IF v_fetchCount > 0 THEN
        sql_query := sql_query || format(' ORDER BY MB.Batch_Id OFFSET %s LIMIT %s', v_skipCount, v_fetchCount);
    END IF;

    EXECUTE sql_query;
END $$;

SELECT * FROM tblModuleBatches;