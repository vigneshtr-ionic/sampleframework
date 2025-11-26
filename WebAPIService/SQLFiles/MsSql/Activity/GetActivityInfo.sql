SELECT
    dad.Original_File_Url AS sharedAccessUrl,
    dad.Created_By AS author,
    dad.Is_Downloadable AS isDownloadable,
    JSON_VALUE(m.Module_MetaData, '$.isPrivate') AS isPrivate,
    STRING_AGG(SKU.User_Context_Id, ', ') AS UserContext,
    a.Activity_Type_Id AS activityTypeId,
    CASE
        WHEN ma.User_ID IS NOT NULL THEN 1
        ELSE 0
    END AS userStatus
FROM
    Module_Activities_Mapping mam
    JOIN Modules m ON mam.Module_ID = m.Module_Id
    JOIN Skills s ON m.Skill_ID = s.Skill_ID
    JOIN Skill_Users_Mapping SKU ON SKU.Skill_ID = s.Skill_ID
    LEFT JOIN Document_Activity_Details dad ON dad.Activity_Id = mam.Activity_Id
    JOIN Activities a ON mam.Activity_Id = a.Activity_Id
    LEFT JOIN Module_Audiences ma ON ma.Module_Id = m.module_Id
    AND ma.User_ID = @userId
WHERE
    SKU.User_ID = @userId
    AND mam.Activity_Id = @activityId
GROUP BY
    dad.Original_File_Url,
    dad.Created_By,
    dad.Is_Downloadable,
    JSON_VALUE(m.Module_MetaData, '$.isPrivate'),
    a.Activity_Type_Id,
    ma.User_ID