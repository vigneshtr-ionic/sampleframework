DECLARE @publishedState INT = 2;
DECLARE @republishedState INT = 4;

DECLARE @query NVARCHAR(MAX) = 
    N'SELECT 
        m.Module_Id AS moduleId,
        m.Version_Number AS versionNumber,
        m.Version_Name AS versionName,
        m.Parent_Module_Id AS parentModuleId,
        m.Module_State AS versionModuleState,
        CAST(ISNULL(JSON_VALUE(m.Module_Metadata, ''$.isReopened''), 0) AS BIT) AS isVersionReopened
    FROM Modules m
    ' + IIF(@getOnlyEnrolled = 1, N'JOIN Module_Audiences ma ON m.Module_Id = ma.Module_Id ', ' ') + '
    WHERE 
        m.Parent_Module_Id = ' + CAST(@parentModuleId AS NVARCHAR(MAX)) + ' 
        ' + IIF(@getOnlyEnrolled = 1, 'AND ma.User_Id = ' + CAST(@userId AS NVARCHAR(MAX)) + ' ', ' ') + '
        AND (' + CAST(@getOnlyPublished AS NVARCHAR(MAX)) + ' = 0 OR m.Module_State IN (' + CAST(@publishedState AS NVARCHAR(5)) + ', ' + CAST(@republishedState AS NVARCHAR(5)) + '))
        AND ISJSON(m.Module_Metadata) > 0
    ORDER BY m.Version_Number DESC';

EXEC(@query);