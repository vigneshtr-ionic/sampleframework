--MSTEAMS(D) - 50004
--This should not be executed - will be executed by ES
--Adding this here for tracking

IF EXISTS (SELECT 1 FROM MOOC_Partners WHERE Partner_Id = 50004)
BEGIN
    PRINT 'MSTEAMS(D) EXISTS';

	WITH cteILTModule AS (
	SELECT 
		m.Module_ID AS ModuleId,
		mb.Batch_Id AS BatchId,
		bs.Module_SessionRecord_Id AS SessionRecordId,
		lsm.Live_Session_Provider_Type AS ProviderType,
		mb.Batch_Status AS BatchStatus
	FROM Modules m
	JOIN Module_Batches mb 
		ON mb.Module_Id = m.Module_ID
	JOIN Batch_Sessions bs 
		ON bs.Module_Id = mb.Module_Id AND bs.Batch_Id = mb.Batch_Id
	JOIN Live_Session_To_Entity_Mappings lsm
		ON lsm.Entity_Id = bs.Module_SessionRecord_Id
	WHERE 
		m.Module_Type = 4
		AND mb.Batch_Status = 3
		AND lsm.Live_Session_Provider_Type = 50004
		AND (bs.Attendance_Sync_Status is null and bs.Attendance_Sync_Type is null)
	)
	UPDATE bs
	SET
		bs.Attendance_Sync_Status = 3,
		bs.Attendance_Sync_Type = 2
	FROM Batch_Sessions bs
	JOIN cteILTModule cte 
		ON bs.Module_SessionRecord_Id = cte.SessionRecordId
		AND bs.Batch_Id = cte.BatchId
		AND bs.Module_Id = cte.ModuleId
		AND cte.BatchStatus = 3;

END
ELSE
BEGIN
    PRINT 'MSTEAMS(D) DOES NOT EXIST';
END