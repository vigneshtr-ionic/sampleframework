INSERT INTO
    Module_Batch_Instructors (
        Module_Id,
        Batch_Id,
        Instructor_User_Id,
        Updated_On,
        Instructor_Rating
    )
SELECT
    DISTINCT BS.Module_Id,
    BS.Batch_Id,
    SI.Instructor_Id AS Instructor_User_Id,
    GETDATE() AS Updated_On,
    0.00 AS Instructor_Rating
FROM
    Session_Instructors SI
    JOIN Batch_Sessions BS ON BS.Module_SessionRecord_Id = SI.Session_Id
    JOIN Users U ON SI.Instructor_Id = u.User_Id
WHERE
    NOT EXISTS (
        SELECT
            1
        FROM
            Module_Batch_Instructors MBI
        WHERE
            MBI.Module_Id = BS.Module_Id
            AND MBI.Batch_Id = BS.Batch_Id
            AND MBI.Instructor_User_Id = SI.Instructor_Id
    );

GO