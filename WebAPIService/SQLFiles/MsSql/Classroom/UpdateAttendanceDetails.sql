UPDATE Batch_Sessions
SET 
    Attendance_Marked_By = @userId,
    Attendance_Marked_On = GETUTCDATE() 
WHERE 
    Module_SessionRecord_Id = @sessionId;
