WITH user_ids AS (
    SELECT jsonb_array_elements_text(@userIds::jsonb)::int AS value
)
SELECT
    u.User_Id AS userId,
    u.Display_Name AS userFullName,
    u.Profile_Pic AS userImageUrl,
    m.Module_Id AS moduleId,
    m.Module_Name AS moduleName,
    jsonb_build_object(
        'batchId', mb.Batch_Id,
        'batchName', mb.Batch_Name,
        'batchEndDate', COALESCE(mb.Batch_End_Date::text, ''),
        'batchStartDate', COALESCE(mb.Batch_Start_Date::text, ''),
        'batchMetaData', COALESCE(mb.Batch_MetaData, '{}'::jsonb),
        'batchStatus', COALESCE(mb.Batch_Status, 0),
        'iltBatchSessions', COALESCE(
            jsonb_agg(
                jsonb_build_object(
                    'moduleSessionRecordId', bs.Module_SessionRecord_Id,
                    'sessionStartDate', bs.Session_Start_Date,
                    'sessionEndDate', bs.Session_End_Date,
                    'sessionName', bs.Session_Name
                )
            ) FILTER (WHERE bs.Module_SessionRecord_Id IS NOT NULL), '[]'::jsonb
        )
    ) AS batchInfo,
    m.Module_Description AS moduleDescription,
    m.Module_Metadata AS metaInformation,
    COALESCE(mb.Batch_Start_Date, CURRENT_TIMESTAMP) AS moduleDate,
    m.Module_Type AS moduleType,
    m.Module_LessonId AS lessonId,
    s.Skill_ID AS skillId,
    s.Skill_Name AS skillName,
    p.Program_Id AS programId,
    p.Program_Name AS programName,
    m.Module_Cost AS moduleCost
FROM Module_Batch_Instructors mbi
INNER JOIN user_ids tblUsers ON tblUsers.value = mbi.Instructor_User_Id
INNER JOIN Modules m ON m.Module_Id = mbi.Module_Id
INNER JOIN Module_Batches mb ON m.Module_Id = mb.Module_Id
    AND mbi.Batch_Id = mb.Batch_Id
INNER JOIN Skills s ON s.Skill_Id = m.Skill_Id
INNER JOIN Programs p ON p.Program_Id = s.Program_Id
INNER JOIN Users u ON u.User_Id = mbi.Instructor_User_Id
LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id
WHERE
    @isFilter = 0
    OR (
        @isFilter = 1
        AND (
            mb.Batch_Start_Date BETWEEN @startdate
            AND @enddate
        )
    )
GROUP BY
    u.User_Id,
    u.Display_Name,
    u.Profile_Pic,
    m.Module_Id,
    m.Module_Name,
    mb.Batch_Id,
    mb.Batch_Name,
    mb.Batch_End_Date,
    mb.Batch_Start_Date,
    mb.Batch_MetaData,
    mb.Batch_Status,
    m.Module_Description,
    m.Module_Metadata,
    m.Module_Type,
    m.Module_LessonId,
    s.Skill_ID,
    s.Skill_Name,
    p.Program_Id,
    p.Program_Name,
    m.Module_Cost;