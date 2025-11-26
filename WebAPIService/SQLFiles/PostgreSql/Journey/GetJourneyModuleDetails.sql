SELECT
    M.Module_ID AS moduleId,
    M.Module_Name AS moduleName,
    M.Module_Type AS moduleType,
    S.Skill_Name AS skillName,
    M.Module_Description AS moduleDescription,
    M.Module_LessonId AS lessonId,
    CASE 
        WHEN M.Module_Metadata IS JSON THEN M.Module_Metadata::text
        ELSE ''
    END AS moduleMetadata,
    COALESCE(M.Version_Number, 1) AS versionNumber
FROM
    Journey_Mandatory_Learning JML
    JOIN Modules M ON JML.Learning_Item_Id = M.Module_ID
    JOIN Skills S ON M.Skill_ID = S.Skill_ID
WHERE
    JML.Journey_Id = @journeyId;