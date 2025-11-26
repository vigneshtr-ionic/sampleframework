DECLARE @syncStatus_Initiated INT = 1;
DECLARE @syncStatus_Completed INT = 3;

UPDATE Batch_Sessions
SET 
    Attendance_Sync_Status = @syncStatus,
    Sync_Initiated_Time = IIF(@syncStatus = @syncStatus_Initiated, GETUTCDATE(), Sync_Initiated_Time) ,
    Sync_Completed_Time =  IIF(@syncStatus = @syncStatus_Completed, GETUTCDATE(), Sync_Completed_Time)
WHERE Module_SessionRecord_Id = @sessionId;