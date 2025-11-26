SELECT
    DISTINCT Course_Id AS courseId
FROM
    (
        SELECT
            courses.Course_Id
        FROM
            Courses courses
            INNER JOIN Course_User_Mapping userCourse ON userCourse.Course_ID = courses.Course_Id
        WHERE
            userCourse.User_Id = @userId
            AND userCourse.User_Context_Id = @contextType
            AND courses.Program_Id = @programId
        UNION
        SELECT
            courses.Course_Id
        FROM
            Courses courses
            INNER JOIN Batches_User_Mapping userBatch ON userBatch.Course_ID = courses.Course_Id
        WHERE
            userBatch.User_Id = @userId
            AND userBatch.User_Context_Id = @contextType
            AND courses.Program_Id = @programId
    ) AS Courses