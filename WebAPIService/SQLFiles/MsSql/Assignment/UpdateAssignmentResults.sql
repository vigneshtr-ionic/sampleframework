UPDATE
    lac
SET
    Activity_Result = agv.Result
FROM
    Learner_Activity_Completion lac
    INNER JOIN Assignment_Grades_View agv ON agv.ActivityId = lac.Activity_Id
    AND agv.UserId = lac.User_Id
WHERE
    lac.Activity_Id = @assignmentId