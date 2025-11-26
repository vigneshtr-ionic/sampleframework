WITH module_ids AS (
    SELECT
        value::int AS value
    FROM
        jsonb_array_elements_text(@moduleIds::jsonb)
)
SELECT
    m.Module_Id AS moduleId,
    m.Module_Description AS moduleDescription,
    m.Module_Name AS moduleName,
    m.Module_Metadata AS metaInformation,
    true AS isEnrolledInSkill,
    m.Module_Type AS moduleType,
    m.Module_Image_URL AS moduleImageUrl,
    m.Skill_ID AS skillId,
    s.Skill_Name AS skillName,
    m.Module_Publish_Date AS publishDate,
    mdv.Discoverability_Settings AS discoverabilityData,
    m.Module_LessonId AS lessonId,
    m.Module_State AS state,
    (m.Module_Metadata->>'sessionPresenterId')::int AS userId,
    m.Module_Cost AS moduleCost
FROM
    Modules m
    INNER JOIN module_ids tbl ON tbl.value = m.Module_Id
    INNER JOIN Skills s ON s.Skill_Id = m.Skill_ID
    INNER JOIN Modules_Discoverability_View mdv ON mdv.Module_Id = m.Module_Id
WHERE
    m.Module_Metadata IS JSON
    AND @isFilter = false
    OR (
        @isFilter = true
        AND (
            (m.Module_Metadata->>'scheduledDate')::timestamp BETWEEN @startdate AND @enddate
        )
    );