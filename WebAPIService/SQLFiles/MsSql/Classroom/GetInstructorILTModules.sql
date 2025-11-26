SELECT
    u.User_Id AS userId,
    u.Display_Name AS userFullName,
    u.Profile_Pic AS userImageUrl,
    m.Module_Id AS moduleId,
    m.Module_Name AS moduleName,
    (
        SELECT
            mb.Batch_Id AS batchId,
            mb.Batch_Name AS batchName,
            ISNULL(mb.Batch_End_Date, '') AS batchEndDate,
            ISNULL(mb.Batch_Start_Date, '') AS batchStartDate,
            ISNULL(mb.Batch_MetaData, '{}') AS batchMetaData,
            ISNULL(mb.Batch_Status, 0) AS batchStatus,
            (
                SELECT
                    bs.Module_SessionRecord_Id AS moduleSessionRecordId,
                    bs.Session_Start_Date AS sessionStartDate,
                    bs.Session_End_Date AS sessionEndDate,
                    bs.Session_Name AS sessionName FOR JSON PATH
            ) AS iltBatchSessions FOR JSON PATH,
            WITHOUT_ARRAY_WRAPPER,
            INCLUDE_NULL_VALUES
    ) AS batchInfo,
    m.Module_Description AS moduleDescription,
    m.Module_Metadata AS metaInformation,
    ISNULL(mb.Batch_Start_Date, GETUTCDATE()) AS moduleDate,
    m.Module_Type AS moduleType,
    m.Module_LessonId AS lessonId,
    s.Skill_ID AS skillId,
    s.Skill_Name AS skillName,
    p.Program_Id AS programId,
    p.Program_Name AS programName,
    m.Module_Cost AS moduleCost
FROM
    Module_Batch_Instructors mbi
    INNER JOIN (
        SELECT
            value
        FROM
            OPENJSON(@userIds)
    ) tblUsers ON tblUsers.value = mbi.Instructor_User_Id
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
    m.Module_Description,
    mb.Batch_Id,
    mb.Batch_Name,
    mb.Batch_End_Date,
    mb.Batch_Status,
    mb.Batch_Start_Date,
    mb.Batch_Status,
    u.User_Id,
    u.Display_Name,
    u.Profile_Pic,
    m.Module_Id,
    m.Module_Name,
    m.Module_Metadata,
    m.Module_Type,
    m.Module_LessonId,
    s.Skill_ID,
    s.Skill_Name,
    p.Program_Id,
    p.Program_Name,
    mb.Batch_MetaData,
    m.Module_Cost,
    bs.Module_SessionRecord_Id,
    bs.Session_Start_Date,
    bs.Session_End_Date,
    bs.Session_Name