SELECT
    Is_Complete
FROM
    Learner_Activity_Completion
WHERE
    Activity_Id = @activityId
    AND User_Id = @userId