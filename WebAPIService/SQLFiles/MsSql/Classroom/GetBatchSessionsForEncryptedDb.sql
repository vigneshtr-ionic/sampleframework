SELECT
    BS.Batch_Id AS batchId,
    BS.Module_Id AS moduleId,
    BS.Module_SessionRecord_Id AS moduleSessionRecordId,
    BS.Session_Start_Date AS sessionStartDate,
    BS.Session_End_Date AS sessionEndDate,
    BS.Session_Name AS sessionName,
    BS.Attendance_Sync_Type AS syncType,
    BS.Attendance_Sync_Status as syncStatus,
    BS.Sync_Initiated_Time as syncInitiatedTime,
    BS.Sync_Completed_Time as syncCompletedTime,
    BS.Attendance_Marked_On as attendanceMarkedOn,
    BS.Attendance_Marked_On as attendanceMarkedOn,
	(SELECT
            u.User_Name
        FROM Users u
        WHERE u.User_Id = BS.Attendance_Marked_By) As attendanceMarkedBy,
    BS.Session_metadata AS iltBatchSessionMeta,
    (
        SELECT
            u.User_Id AS UserId
        FROM Users u
        WHERE u.User_Id = BS.Created_By
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
    ) AS Creator,
    (
        SELECT
            si.Instructor_Id AS UserId,
            si.[Type],
            u.Profile_Pic As ProfilePic
        FROM Session_Instructors si
        JOIN Users u ON u.User_Id = si.Instructor_Id
        WHERE si.Session_Id = BS.Module_SessionRecord_Id
        FOR JSON PATH
    ) AS Presenters
FROM
    Batch_Sessions BS
    JOIN (
        SELECT
            value
        FROM
            OPENJSON(@batchIds)
    ) AS InputBatch ON BS.Module_Id = @moduleId
    AND InputBatch.value = BS.Batch_Id