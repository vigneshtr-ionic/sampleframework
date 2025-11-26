CREATE TEMPORARY TABLE tblBatchSessionDetails (
    batchName TEXT,
    moduleName TEXT,
    sessionName TEXT
);
CREATE TEMP TABLE tblInputParameters 
AS SELECT 
@moduleId as moduleId,
@batchId as batchId,
@sessionId as sessionId;

DO $$
DECLARE
    sql TEXT;
    module_id INT := (SELECT moduleId FROM tblInputParameters);
    batch_id INT := (SELECT batchId FROM tblInputParameters);
    session_id INT := (SELECT sessionId FROM tblInputParameters);
BEGIN
    sql := 'INSERT INTO tblBatchSessionDetails (batchName, moduleName, sessionName)
            SELECT Batch_Name, Module_Name, Session_Name
            FROM Module_Batches AS mb
            JOIN Modules AS m ON m.Module_ID = mb.Module_Id
            LEFT JOIN Batch_Sessions AS bs ON bs.Batch_id = mb.Batch_Id
            WHERE mb.Module_Id = ' || module_id || ' AND mb.Batch_Id = ' || batch_id;
    
    IF session_id IS NOT NULL THEN
        sql := sql || ' AND bs.Module_SessionRecord_Id = ' || session_id;
    END IF;
    
    EXECUTE sql;
END $$;

SELECT * FROM tblBatchSessionDetails;