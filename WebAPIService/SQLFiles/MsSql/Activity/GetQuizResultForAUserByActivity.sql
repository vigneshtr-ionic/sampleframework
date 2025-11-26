SELECT
    Result
FROM
    QuizScore_View
WHERE
    ActivityId = @activityId
    AND UserId = @userId