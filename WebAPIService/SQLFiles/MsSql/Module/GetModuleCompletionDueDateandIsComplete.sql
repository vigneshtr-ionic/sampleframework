SELECT Is_Complete as isCompleted, Completion_Due_Date as completionDueDate
FROM Module_Audiences
WHERE module_Id = @moduleId and user_Id = @userId