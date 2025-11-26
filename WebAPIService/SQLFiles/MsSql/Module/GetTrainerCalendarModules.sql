SELECT
    m.Module_Id AS moduleId,
    m.Module_Description AS moduleDescription,
    m.Module_Name AS moduleName,
    m.Module_Metadata AS metaInformation,
    CAST(1 AS BIT) AS isEnrolledInSkill,
    m.Module_Type AS moduleType,
    m.Module_Image_URL AS moduleImageUrl,
    m.Skill_ID AS skillId,
    s.Skill_Name AS skillName,
    m.Module_Publish_Date AS publishDate,
    mdv.Discoverability_Settings AS discoverabilityData,
    m.Module_LessonId AS lessonId,
    m.Module_State AS state,
    JSON_VALUE(m.Module_Metadata, '$.sessionPresenterId') AS userId,
    m.Module_Cost AS moduleCost
FROM
    Modules m
    INNER JOIN (
        SELECT
            value
        FROM
            OPENJSON(@moduleIds)
    ) AS tbl ON tbl.value = m.Module_Id
    INNER JOIN Skills s ON s.Skill_Id = m.Skill_ID
    INNER JOIN Modules_Discoverability_View mdv ON mdv.Module_Id = m.Module_ID
WHERE
    ISJSON(m.Module_Metadata) > 0
    AND @isFilter = 0
    OR (
        @isFilter = 1
        AND (
            CAST(
                JSON_VALUE(m.Module_Metadata, '$.scheduledDate') AS datetime
            ) BETWEEN @startdate
            AND @enddate
        )
    )