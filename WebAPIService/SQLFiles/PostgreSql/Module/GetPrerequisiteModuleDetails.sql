WITH tblModulePreRequisiteId AS (
    SELECT 
        (json_array_elements_text(@jsonPreRequisiteIds::json)::int) AS preRequisiteId
)
SELECT 
    M.Module_ID AS moduleId, 
    M.Module_Type AS moduleType,
    M.Module_LessonId AS lessonId,
    M.Module_Name AS moduleName,
    COALESCE(MA.User_Id, @userId) AS userId, 
    COALESCE(MA.Is_Complete, false) AS isComplete,
    COALESCE(M.Parent_Module_Id, M.Module_ID) AS parentModuleId
FROM  
    tblModulePreRequisiteId t
    JOIN Modules M 
        ON t.preRequisiteId = M.Module_ID
    LEFT JOIN Module_Audiences MA 
        ON MA.Module_ID = M.Module_ID 
        AND MA.User_Id = @userId;