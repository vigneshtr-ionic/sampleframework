SELECT
    M.Module_ID AS moduleId,
    M.Module_Name AS moduleName,
    M.Module_Type AS moduleType,
    S.Skill_Name AS skillName,
    M.Module_Description AS moduleDescription,
    M.Module_LessonId AS lessonId,
    ISNULL(M.Module_Metadata, '') AS moduleMetadata,
    ISNULL(M.Version_Number, 1) AS versionNumber
FROM
    Journey_Mandatory_Learning JML
    JOIN Modules M ON JML.Learning_Item_Id = CAST(M.Module_ID AS nvarchar(max))
    JOIN Skills S ON M.Skill_ID = S.Skill_ID
WHERE
    JML.Journey_Id = @journeyId