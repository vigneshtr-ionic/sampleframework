/****** Object:  StoredProcedure [dbo].[GetModulesBySearch]    Script Date: 10/01/2024 9:27:40 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetModulesBySearch]
(
	@userId INT,
    @skillId INT,
    @excludeSelfAuthoredModules BIT,
    @isTobeFiltered BIT,
    @isEmptyStringSearch BIT,
    @searchString NVARCHAR(MAX) = NULL,
    @searchStringsForKeywordComparison NVARCHAR(MAX) = NULL,
    @skillIds NVARCHAR(MAX) = NULL,
    @toExcludeEnrolledModules BIT
)
AS
BEGIN  
    DECLARE @liveModuleType INT = 2,
            @moduleStatePublished INT = 2,
            @moduleStateReopened INT = 4,
            @learnerContextType INT = 2;

    --DROP TABLE IF EXISTS #tblSkillIds, #tblSearchStrings, #tblSearchStringKeyWords;

    CREATE TABLE #tblSkillIds (
        skillId INT
    );

    CREATE TABLE #tblSearchStrings (
        searchString NVARCHAR(MAX)
    );

    CREATE TABLE #tblSearchStringKeyWords (
        searchString NVARCHAR(MAX)
    );

    INSERT INTO #tblSkillIds
    SELECT VALUE FROM OPENJSON(@skillIds) 
    WHERE ISJSON(@skillIds) = 1;

    INSERT INTO #tblSearchStrings
    SELECT LOWER(VALUE) FROM OPENJSON(@searchString)
    WHERE ISJSON(@searchString) = 1;

    INSERT INTO #tblSearchStringKeyWords
    SELECT LOWER(VALUE) FROM OPENJSON(@searchStringsForKeywordComparison) 
    WHERE ISJSON(@searchStringsForKeywordComparison) = 1;

    SELECT DISTINCT
        m.Module_Id AS moduleId,
        m.Module_State AS [state],
        m.Skill_Id AS skillId,
        s.Skill_Name AS skillName,
        m.Module_Author AS authorUserId,
        m.Module_Publish_Date AS publishDate,
        m.Module_Due_Date AS moduleDueDate,
        m.Module_Type AS moduleType,
        CAST(m.Average_Rating AS DECIMAL(18, 2)) AS rating,
        m.Module_Image_Url AS moduleImageUrl,
        m.Module_Activity_Count AS activityCount,
        m.Module_Est_Time AS estimatedTime,
        m.Module_Name AS [name],
        m.Version_Name AS versionName,
        m.Version_Number AS versionNumber,
        m.Parent_Module_Id AS parentModuleId,
        CAST((SELECT COUNT(1) FROM Module_Prerequisites WHERE Module_Id = m.Module_Id) AS INT) AS preRequisiteCount,
        CAST((SELECT COUNT(1) FROM Module_Audiences WHERE Module_Id = m.Module_Id AND Is_Complete = 1) AS INT) AS completedLearnersCount,
        CAST((SELECT COUNT(1) FROM Module_Audiences WHERE Module_Id = m.Module_Id) AS INT) AS allLearnersCount,
        CAST((SELECT count(1) FROM Skill_Users_Mapping WHERE Skill_Id = s.Skill_ID AND User_Id = @userId AND User_Context_Id = @learnerContextType) AS BIT) AS isEnrolledInSkill,
        CAST(ISNULL((SELECT Current_Competency_Level FROM Skill_Users_Mapping WHERE Skill_Id = s.Skill_ID AND User_Id = @userId AND User_Context_Id =2),0) AS INT) AS targetCompetencyLevel,
        m.Module_LessonId AS lessonId,
        m.Module_Metadata AS metaInformation,
        m.Module_Cost AS moduleCost,
        CAST(CASE WHEN m.Is_Retired = 1 THEN 1 ELSE 0 END AS BIT) AS isRetired,
        m.Removed_On AS removedOn,
        CASE WHEN ma.Module_Id IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS isEnrolledAlready,
        -- Build participationLog JSON (primary + additional batches)
        ISNULL(
            CASE 
                WHEN EXISTS (
                    SELECT 1 FROM dbo.Module_Participation_Log mpl_check
                    WHERE mpl_check.Module_Id = ma.Module_Id
                        AND mpl_check.User_Id = ma.User_Id
                ) THEN
                    (
                        SELECT
                            (
                                -- AdditionalParticipationLogs
                                SELECT 
                                    NULL AS userName,
                                    mpl.Batch_Id AS batchId,
                                    mpl.Attendance AS attendance,
                                    mpl.Comments AS comments,
                                    ISNULL((
                                        SELECT 
                                            mspl.Session_Id AS sessionId,
                                            mspl.Join_Url AS joinUrl,
                                            mspl.Attendance AS attendance,
                                            mspl.Comments AS comments,
                                            JSON_QUERY('[]') AS sessionParticipationLog,
                                            mspl.Is_By_QR_Code AS isByQrCode,
                                            mspl.Scanned_On AS scannedOn
                                        FROM dbo.Module_Session_Participation_Log mspl
                                        WHERE mspl.Module_Id = ma.Module_Id
                                            AND mspl.User_Id = ma.User_Id
                                            AND ISNULL(mspl.Batch_Id, 0) = ISNULL(mpl.Batch_Id, 0)
                                        FOR JSON PATH, INCLUDE_NULL_VALUES
                                    ), '[]') AS sessionParticipationLog,
                                    mpl.Is_By_QR_Code AS isByQrCode,
                                    mpl.Scanned_On AS scannedOn
                                FROM dbo.Module_Participation_Log mpl
                                WHERE mpl.Module_Id = ma.Module_Id
                                    AND mpl.User_Id = ma.User_Id
                                    AND ISNULL(mpl.Batch_Id, 0) <> ISNULL(ma.Audience_Batch_Id, 0)
                                FOR JSON PATH, INCLUDE_NULL_VALUES
                            ) AS additionalParticipationLogs,

                            -- Primary batch
                            NULL AS userName,
                            ma.Audience_Batch_Id AS batchId,
                            mpl_primary.Attendance AS attendance,
                            mpl_primary.Comments AS comments,
                            ISNULL((
                                SELECT 
                                    mspl.Session_Id AS sessionId,
                                    mspl.Join_Url AS joinUrl,
                                    mspl.Attendance AS attendance,
                                    mspl.Comments AS comments,
                                    JSON_QUERY('[]') AS sessionParticipationLog,
                                    mspl.Is_By_QR_Code AS isByQrCode,
                                    mspl.Scanned_On AS scannedOn
                                FROM dbo.Module_Session_Participation_Log mspl
                                WHERE mspl.Module_Id = ma.Module_Id
                                    AND mspl.User_Id = ma.User_Id
                                    AND ISNULL(mspl.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
                                FOR JSON PATH, INCLUDE_NULL_VALUES
                            ), '[]') AS sessionParticipationLog,
                            mpl_primary.Is_By_QR_Code AS isByQrCode,
                            mpl_primary.Scanned_On AS scannedOn
                        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
                    )
                ELSE NULL
            END, 
            ''  -- Return empty string if no participation data exists
        ) as participationLog,
        -- Build audienceMeta JSON (primary + additional batches)
        ISNULL(
            CASE 
                WHEN EXISTS (
                    SELECT 1 FROM dbo.Module_Audience_Metadata mam_check
                    WHERE mam_check.Module_Id = ma.Module_Id
                        AND mam_check.User_Id = ma.User_Id
                ) THEN
                    (
                        SELECT
                            (
                                -- AdditionalBatches
                                SELECT 
                                    mam.Enrollment_Type AS enrollmentType,
                                    mam.Participant_Mode AS participantMode,
                                    mam.Webhook_Response AS webhookResponse,                    
                                    mam.Batch_Id AS batchId,
                                    NULL AS viewSource
                                FROM dbo.Module_Audience_Metadata mam
                                WHERE mam.Module_Id = ma.Module_Id
                                    AND mam.User_Id = ma.User_Id
                                    AND ISNULL(mam.Batch_Id, 0) <> ISNULL(ma.Audience_Batch_Id, 0)
                                FOR JSON PATH, INCLUDE_NULL_VALUES
                            ) AS additionalBatches,
                            -- Primary batch metadata
                            mam_primary.Enrollment_Type AS enrollmentType,
                            mam_primary.Participant_Mode AS participantMode,
                            mam_primary.Webhook_Response AS webhookResponse,
                            ma.Audience_Batch_Id AS batchId,
                            NULL AS viewSource
                        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
                    )
                ELSE NULL
            END,
            ''  -- Return empty string if no audience metadata exists
        ) as audienceMeta,
        ma.Started_On AS startedOn,
        ISNULL(ma.Enrollment_Type, 0) AS enrollmentType,
        ma.Is_Complete AS isComplete,
        ma.Completed_On AS completedOn,
        ISNULL(ma.Completion_Percentage, 0) AS completionPercentage,
        ma.Completion_Due_Date AS completionDueDate,
        p.Program_Name AS programName,
        mdv.Discoverability_Settings AS discoverabilityData,
        ISNULL((SELECT
                    a.Activity_Name AS [name],
                    a.Activity_Type_ID AS activityType
                FROM Module_Activities_Mapping mam
                JOIN Activities a ON mam.Activity_ID = a.Activity_ID
                WHERE mam.Module_Id = m.Module_Id
                FOR JSON PATH
                ),'[]') AS activities
    FROM
        Modules m
    INNER JOIN Skills s ON s.Skill_Id = m.Skill_Id
    INNER JOIN Programs p ON p.Program_Id = s.Program_Id
    INNER JOIN Modules_Discoverability_View mdv ON mdv.Module_Id = m.Module_Id
    INNER JOIN (
        SELECT
            MAX(Md.Version_Number) as versionNumber,ISNULL(Md.Parent_Module_Id,Md.Module_Id) as moduleId
        FROM Modules Md
        GROUP By ISNULL(Md.Parent_Module_Id,Md.Module_Id)
    )maxVersion ON (ISNULL(m.Parent_Module_Id,m.Module_Id) = maxVersion.moduleId) AND (maxVersion.versionNumber IS NULL OR m.Version_Number = maxVersion.versionNumber)
    LEFT JOIN Module_Audiences ma ON ma.Module_Id = m.Module_Id AND ma.User_Id = @userId
    LEFT JOIN dbo.Module_Participation_Log mpl_primary 
        ON mpl_primary.Module_Id = ma.Module_Id 
        AND mpl_primary.User_Id = ma.User_Id 
        AND ISNULL(mpl_primary.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
    LEFT JOIN dbo.Module_Audience_Metadata mam_primary 
        ON mam_primary.Module_Id = ma.Module_Id 
        AND mam_primary.User_Id = ma.User_Id 
        AND ISNULL(mam_primary.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
    WHERE
        (m.Allow_Self_Enrollment = 1 OR ma.User_Id IS NOT NULL)
        AND (@excludeSelfAuthoredModules = 0 OR @isTobeFiltered = 0 OR m.Module_Author <> @userId)
        AND (
            1 = (
                CASE
                WHEN @isEmptyStringSearch = 1 THEN 1
                WHEN EXISTS (SELECT 1 FROM #tblSearchStrings WHERE m.Module_Description LIKE '%' + ISNULL(searchString, '') + '%') THEN 1
                WHEN EXISTS (SELECT 1 FROM #tblSearchStrings WHERE ISNULL(searchString, '') LIKE '%' + m.Module_Name + '%') THEN 1
                WHEN EXISTS (SELECT 1 FROM #tblSearchStringKeyWords WHERE ISNULL(m.Search_Keywords, '') LIKE '%' + searchString + '%') THEN 1
                WHEN EXISTS (SELECT 1 FROM module_tag_mapping mtm JOIN module_tags mt ON mt.Tag_Id = mtm.Module_Id
                    WHERE m.Module_ID = mtm.Module_Id AND @searchString LIKE '%' + ISNULL(mt.Tag_Name, '') + '%') THEN 1
                WHEN EXISTS (SELECT 1 FROM Activities a JOIN Module_Activities_Mapping mam ON a.Activity_ID = mam.Activity_ID
                    WHERE mam.Module_ID = m.Module_Id AND @searchString LIKE '%' + ISNULL(a.Activity_Name, '') + '%') THEN 1
                ELSE 0
                END
            )
        )
        AND (@skillId = 0 OR (@skillId = -1 AND 1 = (CASE WHEN EXISTS (SELECT 1 FROM #tblSkillIds WHERE #tblSkillIds.skillId = m.Skill_ID) THEN 1 ELSE 0 END)) OR m.Skill_ID = @skillId)
        AND (m.Module_Type = @liveModuleType OR m.Module_State = @moduleStatePublished OR m.Module_State = @moduleStateReopened)
        AND (@toExcludeEnrolledModules = 1 OR ma.Module_Id IS NULL);
END
GO