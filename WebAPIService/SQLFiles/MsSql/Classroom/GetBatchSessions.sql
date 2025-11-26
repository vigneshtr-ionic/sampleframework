SELECT 
    BS.Batch_Id AS batchId,
    BS.Module_Id AS moduleId,
    BS.Module_SessionRecord_Id AS moduleSessionRecordId,
    BS.Session_Start_Date AS sessionStartDate,
    BS.Session_End_Date AS sessionEndDate,
    BS.Session_Name AS sessionName,
    BS.Attendance_Sync_Type AS syncType,
    BS.Attendance_Sync_Status AS syncStatus,
    BS.Sync_Initiated_Time AS syncInitiatedTime,
    BS.Sync_Completed_Time AS syncCompletedTime,
    BS.Attendance_Marked_On AS attendanceMarkedOn,
    UMarked.User_Name AS attendanceMarkedBy,
    BS.Session_metadata AS iltBatchSessionMeta,
    (
        SELECT 
            u.User_Id AS UserId,
            u.Email AS Email
        FROM Users u
        WHERE u.User_Id = BS.Created_By
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
    ) AS Creator,
    (
        SELECT 
            si.Instructor_Id AS UserId,
            si.[Type],
            u.User_Name AS UserName,
            u.Email,
            u.First_Name AS FirstName,
            u.Last_Name AS LastName,
            u.Profile_Pic AS ProfilePic
        FROM Session_Instructors si
        JOIN Users u ON u.User_Id = si.Instructor_Id
        WHERE si.Session_Id = BS.Module_SessionRecord_Id
        FOR JSON PATH
    ) AS Presenters
FROM Batch_Sessions BS
LEFT JOIN Users UMarked ON UMarked.User_Id = BS.Attendance_Marked_By
WHERE BS.Module_Id = @moduleId;