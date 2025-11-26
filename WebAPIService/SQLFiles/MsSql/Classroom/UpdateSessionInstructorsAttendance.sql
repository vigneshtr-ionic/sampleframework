--DECLARE @json NVARCHAR(MAX) = N'[{"UserId":124, "Attendance_Percentage": 50},{"UserId":90925, "Attendance_Percentage": 50}]';
--DECLARE @sessionId int = 12144;

DECLARE @ParsedJSON TABLE (
    [Instructor_Id] INT,
    Attendance_Percentage FLOAT
);


INSERT INTO @ParsedJSON ([Instructor_Id], Attendance_Percentage)
SELECT
    [Instructor_Id],
    Attendance_Percentage
FROM OPENJSON(@json)
WITH (
    [Instructor_Id] INT '$.UserId',
    Attendance_Percentage FLOAT
);

UPDATE si
	SET si.Attendance_Percentage = p.Attendance_Percentage,
        si.Updated_On = GETDATE(),
        si.Updated_by = @currentUserId
FROM Session_Instructors si
JOIN @ParsedJSON p ON si.[Instructor_Id] = p.[Instructor_Id]
where Session_Id=@sessionId


SELECT SI.* FROM Session_Instructors SI
JOIN @ParsedJSON p ON SI.[Instructor_Id] = p.[Instructor_Id]
where Session_Id=@sessionId
