SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetAllModulesByIds]    
    @userId int,
    @moduleIds NVARCHAR(MAX),
    @isLearner bit
AS  
      
BEGIN
    DROP TABLE IF EXISTS #tblModuleIds
    CREATE TABLE #tblModuleIds
    (
        moduleId int
    )
    INSERT INTO #tblModuleIds
    SELECT value FROM OPENJSON(@moduleIds)

    SELECT DISTINCT
        CAST(m.Module_Id as INT) as moduleId,
        CAST(m.Module_State as INT) as state,
        CAST(m.Skill_Id as INT) as skillId,
        s.Skill_Name as skillName,
        CAST(m.Module_Author as INT) as authorUserId,
        CAST(m.Module_Publish_Date as DATETIME) as publishDate,
        CAST(m.Module_Due_Date as DATETIME) as moduleDueDate,
        CAST(m.Module_Type as INT) as moduleType,
        CAST(m.Average_Rating as DECIMAL(18,2)) as rating,
        CAST(m.Module_Image_Url as NVARCHAR(MAX)) as moduleImageUrl,
        CAST(m.Module_Activity_Count as INT) as activityCount,
        CAST(m.Module_Est_Time as INT) as estimatedTime,
        CAST(m.Module_Name as NVARCHAR(MAX)) as name,
        CAST((Select Count(1) From Module_Prerequisites where Module_Id = m.Module_Id) as INT) as preRequisiteCount,
        CAST((Select Count(1) From Module_Audiences where Module_Id = m.Module_Id and Is_Complete = 1) as INT) as completedLearnersCount,
        CAST((Select Count(1) From Module_Audiences where Module_Id = m.Module_Id) as INT) as allLearnersCount,
        CASE WHEN sm.User_Id IS NOT NULL THEN CAST(1 as bit) ELSE CAST(0 as bit) END as isEnrolledInSkill,
        CAST(ISNULL(sm.Current_Competency_Level,0) as INT) as targetCompetencyLevel,
        CAST(m.Module_LessonId as INT) as lessonId,
        CAST(m.Module_Metadata as NVARCHAR(MAX)) as metaInformation,
        m.Module_Cost AS moduleCost, 
        CAST(CASE WHEN m.Is_Retired = 1 THEN 1 ELSE 0 END AS bit) AS isRetired,
        CAST (m.Removed_On AS DATETIME) AS removedOn,
        m.Version_Number as versionNumber,
        m.Version_Name as versionName,
        m.Parent_Module_Id as parentModuleId,
        
        -- Learner-specific fields
        CASE 
            WHEN @isLearner = 1 AND ma.Module_Id IS NOT NULL THEN CAST(1 as bit) 
            WHEN @isLearner = 1 THEN CAST(0 as bit)
            ELSE NULL 
        END as isEnrolledAlready,
        
        -- Build participationLog JSON (primary + additional batches)
        CASE 
            WHEN @isLearner = 1 THEN 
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
                                            (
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
                                            ) AS sessionParticipationLog,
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
                                    (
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
                                    ) AS sessionParticipationLog,
                                    mpl_primary.Is_By_QR_Code AS isByQrCode,
                                    mpl_primary.Scanned_On AS scannedOn
                                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
                            )
                        ELSE NULL
                    END, 
                    ''  -- Return empty string if no participation data exists
                )
            ELSE NULL 
        END as participationLog,

        -- Build audienceMeta JSON (primary + additional batches)
        CASE 
            WHEN @isLearner = 1 THEN 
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
                )
            ELSE NULL 
        END as audienceMeta,

        CASE 
            WHEN @isLearner = 1 THEN ma.Started_On 
            ELSE NULL 
        END as startedOn,
        CASE 
            WHEN @isLearner = 1 THEN CAST(ISNULL(ma.Enrollment_Type,0) as INT) 
            ELSE NULL 
        END as enrollmentType,
        CASE 
            WHEN @isLearner = 1 THEN CAST(ma.Is_Complete as BIT) 
            ELSE NULL 
        END as isComplete,
        CASE 
            WHEN @isLearner = 1 THEN ma.Completed_On 
            ELSE NULL 
        END as completedOn,
        CASE 
            WHEN @isLearner = 1 THEN ISNULL(ma.Completion_Percentage,0) 
            ELSE NULL 
        END as completionPercentage,
        CASE 
            WHEN @isLearner = 1 THEN ma.Completion_Due_Date 
            ELSE NULL 
        END as completionDueDate,
        
        p.Program_Name as programName,
        CASE WHEN smmav.User_Id IS NOT NULL THEN CAST(1 as bit) ELSE CAST(0 as bit) END as isAccessible,
        mdv.Discoverability_Settings as discoverabilityData
        
    FROM Modules m
    INNER JOIN #tblModuleIds tmi on tmi.moduleId = m.Module_Id
    INNER JOIN Skills s on s.Skill_Id = m.Skill_Id
    INNER JOIN Programs p on p.Program_Id = s.Program_Id
    INNER JOIN Modules_Discoverability_View mdv on mdv.Module_Id = m.Module_Id
    LEFT JOIN Module_Audiences ma on ma.Module_Id = m.Module_Id 
        AND ma.user_Id = CASE WHEN @isLearner = 1 THEN @userId ELSE NULL END
        AND @isLearner = 1
    LEFT JOIN dbo.Module_Participation_Log mpl_primary 
        ON mpl_primary.Module_Id = ma.Module_Id 
        AND mpl_primary.User_Id = ma.User_Id 
        AND ISNULL(mpl_primary.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
        AND @isLearner = 1
    LEFT JOIN dbo.Module_Audience_Metadata mam_primary 
        ON mam_primary.Module_Id = ma.Module_Id 
        AND mam_primary.User_Id = ma.User_Id 
        AND ISNULL(mam_primary.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
        AND @isLearner = 1
    LEFT JOIN Skill_Users_Mapping sm on sm.Skill_Id = s.Skill_Id 
        AND sm.User_Id = @userId 
        AND User_Context_Id = 2
    LEFT JOIN Skill_Master_Modules_Accessibility_View smmav on smmav.Skill_Id = s.Skill_Id 
        AND smmav.Module_Id = m.Module_Id 
        AND smmav.User_Id = @userId

    DROP TABLE IF EXISTS #tblModuleIds
END
GO