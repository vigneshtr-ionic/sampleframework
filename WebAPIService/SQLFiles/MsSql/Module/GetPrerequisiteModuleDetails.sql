CREATE TABLE #tblModulePreRequisiteId
(
    preRequisiteId INT
);

INSERT INTO #tblModulePreRequisiteId
SELECT 
    value 
FROM 
    OPENJSON(@jsonPreRequisiteIds);

SELECT 
    M.Module_ID AS moduleId, 
    M.Module_Type AS moduleType,
    M.Module_LessonId AS lessonId,
    M.Module_Name AS moduleName,
    ISNULL(MA.User_Id, @userId) AS userId, 
    ISNULL(MA.Is_Complete, 0) AS isComplete,
    ISNULL(M.Parent_Module_Id, M.Module_Id) AS parentModuleId
FROM  
    #tblModulePreRequisiteId 
    JOIN Modules M 
        ON #tblModulePreRequisiteId.preRequisiteId = M.Module_ID
    LEFT JOIN Module_Audiences MA 
        ON MA.Module_ID = M.Module_ID 
        AND MA.User_Id = @userId;