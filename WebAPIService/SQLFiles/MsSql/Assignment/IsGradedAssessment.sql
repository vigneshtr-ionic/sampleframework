SELECT
    CAST(
        JSON_VALUE(Grading_Settings, '$.allowGrading') AS BIT
    )
FROM
    Assignments
WHERE
    Assignment_Id = @assignmentId
    AND ISJSON(Grading_Settings) = 1