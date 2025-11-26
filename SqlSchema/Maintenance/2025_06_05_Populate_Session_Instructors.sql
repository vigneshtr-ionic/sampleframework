IF NOT EXISTS (SELECT 1 FROM Session_Instructors)
BEGIN
    WITH Combined AS (
        -- Priority 1: From JSON metadata
        SELECT
            s.Entity_Id AS Session_Id,
            CAST(JSON_VALUE(s.Mapping_Meta_Data, '$.sessionPresenterId') AS INT) AS Instructor_Id,
            bs.Created_By AS Created_By,
            1 AS Priority
        FROM Live_Session_To_Entity_Mappings s
        JOIN Batch_Sessions bs ON bs.Module_SessionRecord_Id = s.Entity_Id
        WHERE
            ISJSON(s.Mapping_Meta_Data) > 0 AND
            JSON_VALUE(s.Mapping_Meta_Data, '$.sessionPresenterId') IS NOT NULL AND
            s.Entity_type = 1

        UNION

        -- Priority 2: Created_By instructor
        SELECT
            s.Module_SessionRecord_Id AS Session_Id,
            s.Created_By AS Instructor_Id,
            s.Created_By AS Created_By,
            2 AS Priority
        FROM Batch_Sessions s
        JOIN Module_Batch_Instructors i
            ON s.Batch_Id = i.Batch_Id AND i.Instructor_User_Id = s.Created_By

        UNION

        -- Priority 3: Other instructors
        SELECT
            s2.Module_SessionRecord_Id AS Session_Id,
            i2.Instructor_User_Id AS Instructor_Id,
            s2.Created_By AS Created_By,
            3 AS Priority
        FROM Batch_Sessions s2
        JOIN Module_Batch_Instructors i2
            ON s2.Batch_Id = i2.Batch_Id AND i2.Instructor_User_Id <> s2.Created_By
    ),
    Deduplicated AS (
        SELECT *,
            ROW_NUMBER() OVER (PARTITION BY Session_Id, Instructor_Id ORDER BY Priority ASC) AS dup_rn
        FROM Combined
    ),
    Top2PerSession AS (
        SELECT *,
            ROW_NUMBER() OVER (PARTITION BY Session_Id ORDER BY Priority, Instructor_Id) AS rn
        FROM Deduplicated
        WHERE dup_rn = 1
    ),
    FinalResult AS (
        SELECT
            Session_Id,
            Instructor_Id,
            CASE
                WHEN rn = 1 THEN 'Primary'
                WHEN rn = 2 THEN 'Secondary'
            END AS Type,
            NULL AS Attendance_Percentage,
            Created_By,
            GETDATE() AS Created_On,
            Created_By AS Updated_By,
            GETDATE() AS Updated_On
        FROM Top2PerSession
        WHERE rn <= 2
    )
    INSERT INTO Session_Instructors (
        Session_Id, Instructor_Id, Type, Attendance_Percentage,
        Created_By, Created_On, Updated_By, Updated_On
    )
    SELECT
        Session_Id, Instructor_Id, Type, Attendance_Percentage,
        Created_By, Created_On, Updated_By, Updated_On
    FROM FinalResult;
END
