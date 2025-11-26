SELECT
    DISTINCT userBatch.Course_ID AS courseId
FROM
    Courses courses
    INNER JOIN Batches_User_Mapping userBatch ON userBatch.Course_ID = courses.Course_Id
WHERE
    userBatch.User_Id = @userId
    AND userBatch.User_Context_Id = @contextType
    AND (
        courses.Program_Id = @programId
        OR @programId = 0
    )