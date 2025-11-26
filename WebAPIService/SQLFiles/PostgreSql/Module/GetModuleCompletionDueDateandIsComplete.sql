SELECT
    Is_Complete as isCompleted,
    Completion_Due_Date as completionDueDate
FROM
    Module_Audiences
WHERE
    module_Id = @moduleId
    AND user_Id = @userId;