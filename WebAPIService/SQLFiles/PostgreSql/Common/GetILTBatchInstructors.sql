SELECT
    DISTINCT Instructor_User_Id
FROM
    Module_Batch_Instructors
WHERE
    Module_Id = @moduleId