-- DECLARE @json NVARCHAR(MAX) =
-- N'[
--   {"Session_Id":1,"UserId":5,"Type":"Primary"},
--   {"Session_Id":1,"UserId":6,"Type":"Secondary"},
--   {"Session_Id":2,"UserId":6,"Type":"Primary"},
--   {"Session_Id":2,"UserId":8,"Type":"Secondary"}
-- ]';
-- DECLARE @currentUserId INT = 124;

-- Step 1: Parse JSON into a table variable
DECLARE @ParsedJSON TABLE (
    [Session_Id] INT,
    [Instructor_Id] INT,
    [Type] NVARCHAR(100)
);

INSERT INTO @ParsedJSON ([Session_Id], [Instructor_Id], [Type])
SELECT
    [Session_Id],
    [Instructor_Id],
    [Type]
FROM OPENJSON(@json)
WITH (
    [Session_Id] INT,
    [Instructor_Id] INT '$.UserId',
    [Type] NVARCHAR(100)
);

INSERT INTO dbo.Session_Instructors (
    [Session_Id],
    [Instructor_Id],
    [Type],
    [Attendance_Percentage],
	[Created_By],
    [Created_On],
	[Updated_By],
    [Updated_On]
)
SELECT
    p.[Session_Id],
    p.[Instructor_Id],
    CAST(p.[Type] AS NVARCHAR(100)) [Type],
    NULL [Attendance_Percentage],
	@currentUserId [Created_By],
    GETUTCDATE() [Created_On],
	@currentUserId [Updated_By],
    GETUTCDATE() [Updated_On]
FROM @ParsedJSON p
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Session_Instructors si
    WHERE si.[Session_Id] = p.[Session_Id]
      AND si.[Instructor_Id] = p.[Instructor_Id]
);
