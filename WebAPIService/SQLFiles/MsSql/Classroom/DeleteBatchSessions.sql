--DECLARE @sessionIds NVARCHAR(MAX) = '[10907]';
--DECLARE @moduleId INT = 24107;

-- Step 1: Delete from Session_Instructors using inline OPENJSON
INSERT INTO Session_Instructors_DELETED (
    Session_Id,
    Instructor_Id,
    Type,
    Attendance_Percentage,
    Created_By,
    Created_On,
    Updated_By,
    Updated_On
)
SELECT 
    SI.Session_Id,
    SI.Instructor_Id,
    SI.Type,
    SI.Attendance_Percentage,
    SI.Created_By,
    SI.Created_On,
    SI.Updated_By,
    SI.Updated_On
FROM Session_Instructors SI
JOIN (
    SELECT CAST(value AS INT) AS SessionId
    FROM OPENJSON(@sessionIds)
) AS ID ON ID.SessionId = SI.Session_Id;

DELETE SI
FROM Session_Instructors SI
JOIN (
    SELECT CAST(value AS INT) AS SessionId
    FROM OPENJSON(@sessionIds)
) AS ID ON ID.SessionId = SI.[Session_Id];

-- Step 2: Archive to Batch_Sessions_DELETED
INSERT INTO Batch_Sessions_DELETED (
    Module_Id,
    Module_SessionRecord_Id,
    Session_Name,
    Session_Start_Date,
    Session_End_Date,
    Updated_On,
    Batch_id,
    Session_metadata
)
SELECT
    BS.Module_Id,
    BS.Module_SessionRecord_Id,
    BS.Session_Name,
    BS.Session_Start_Date,
    BS.Session_End_Date,
    BS.Updated_On,
    BS.Batch_id,
    BS.Session_metadata
FROM Batch_Sessions BS
JOIN (
    SELECT CAST(value AS INT) AS SessionId
    FROM OPENJSON(@sessionIds)
) AS ID ON ID.SessionId = BS.Module_SessionRecord_Id
WHERE BS.Module_Id = @moduleId;

-- Step 3: Delete from Batch_Sessions
DELETE BS
FROM Batch_Sessions BS
JOIN (
    SELECT CAST(value AS INT) AS SessionId
    FROM OPENJSON(@sessionIds)
) AS ID ON ID.SessionId = BS.Module_SessionRecord_Id
WHERE BS.Module_Id = @moduleId;
