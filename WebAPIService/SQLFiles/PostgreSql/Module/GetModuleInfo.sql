SELECT
    Module_ID AS moduleId,
    Module_Metadata AS metaInformation,
    Module_Type AS moduleType,
    Skill_ID AS skillId,
    Module_State AS state,
    Module_Name AS name,
    Target_Competency_Level AS targetCompetencyLevel,
    Allow_Self_Enrollment AS allowSelfEnrollment,
    Search_Keywords AS searchKeywords,
    Module_Publish_Date AS publishDate,
    Module_Due_Date AS moduleDueDate,
    Module_Completion_Days AS moduleCompletionDays
FROM
    MODULES
WHERE
    Module_ID = @moduleId