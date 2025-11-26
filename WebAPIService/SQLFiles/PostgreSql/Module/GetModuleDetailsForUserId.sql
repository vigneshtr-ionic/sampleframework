SELECT 
    m.Module_ID AS moduleId,
    m.Module_Name AS moduleName,
    m.Skill_ID AS skillId,
    s.Skill_Name AS skillName,
    p.Program_Id AS programId,
    p.Program_Name AS programName,
    c.Category_Id AS categoryId,
    c.Category_Name AS categoryName,
    ma.Completed_On AS moduleCompletionDate,
    ma.Published_On AS moduleEnrollmentDate,
    ma.Completion_Due_Date AS moduleCompletionDueDate
FROM
    Modules m
JOIN
    Skills s ON m.Skill_ID = s.Skill_ID
JOIN
    Programs p ON s.Program_Id = p.Program_Id
LEFT JOIN
    Program_Categories c ON p.Program_Category_Id = c.Category_Id
JOIN
    Module_Audiences ma ON m.Module_ID = ma.Module_ID
WHERE
    m.Module_ID = @moduleId
    AND ma.User_Id = @userId
LIMIT 1
