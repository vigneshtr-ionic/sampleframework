--DECLARE @moduleId INT = 24222;
--DECLARE @batchId INT = 13514;

SELECT
    BS.Batch_Id AS batchId,
    BS.Module_Id AS moduleId,
    BS.Module_SessionRecord_Id AS moduleSessionRecordId,
    BS.Session_Start_Date AS sessionStartDate,
    BS.Session_End_Date AS sessionEndDate,
    BS.Session_Name AS sessionName,
    BS.Session_metadata AS iltBatchSessionMeta,
    BS.Attendance_Sync_Type AS syncType,
    BS.Attendance_Sync_Status AS syncStatus,
    BS.Module_SessionRecord_Id AS sessionId,
    (
        SELECT
            u.User_Id AS UserId,
            u.User_Name AS UserName,
            u.Email,
            u.First_Name AS FirstName,
            u.Last_Name AS LastName,
            u.Profile_Pic AS ProfilePic
        FROM Users u
        WHERE u.User_Id = BS.Created_By
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
    ) AS Creator,
    (
        SELECT
            si.Instructor_Id AS UserId,
            si.[Type],
            si.Attendance_Percentage,
			CONCAT(uu.first_name, ' ', uu.last_name) AS Updated_By,
			si.Updated_On,
			u.User_Name AS UserName,
			u.Email,
			u.First_Name AS FirstName,
			u.Last_Name AS LastName,
			u.Profile_Pic As ProfilePic
        FROM Session_Instructors si
		JOIN Users u ON u.User_Id = si.Instructor_Id
		LEFT JOIN Users uu ON uu.User_Id = si.Updated_By
        WHERE si.Session_Id = BS.Module_SessionRecord_Id
        FOR JSON PATH
    ) AS Presenters
FROM
    Batch_Sessions BS
WHERE
    BS.Module_Id = @moduleId
    AND BS.Batch_id = @batchId
    AND (@sessionId IS NULL OR BS.Module_SessionRecord_Id = @sessionId);
