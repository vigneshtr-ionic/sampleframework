DECLARE @live INT = 2;
DECLARE @classroom INT = 4;
DECLARE @published INT = 2;
DECLARE @rePublished INT = 4;

-- DECLARE @isFilter INT = 0;
-- DECLARE @startdate INT = NULL;
-- DECLARE @enddate INT = NULL;
-- DECLARE @userIds NVARCHAR(MAX) = '[1488,264181,264182,264183,264184,264185,264186,140,139,369241]';

SELECT
    DISTINCT u.User_Id AS userId,
    u.Display_Name AS userFullName,
    u.Profile_Pic AS userImageUrl,
    m.Module_ID AS moduleId,
    m.Module_Name AS moduleName,
    m.Module_Description AS moduleDescription,
    m.Module_Metadata AS metaInformation,
    m.Module_Type AS moduleType,
    m.Module_Image_URL AS moduleImageUrl,
    m.Module_Publish_Date AS publishDate,
    m.Module_LessonId AS lessonId,
    m.Module_State AS state,
    ma.Is_Complete AS isComplete,
    (
        SELECT
            Count(1)
        FROM
            Module_Audiences
        WHERE
            Module_Id = m.Module_Id
    ) AS allLearnersCount,
    (
        SELECT
            Count(1)
        FROM
            Module_Audiences
        WHERE
            Module_Id = m.Module_Id
            AND Is_Complete = 1
    ) AS completedLearnersCount,
    -- Build audienceMeta JSON (primary + additional batches)
    (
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
							ISNULL((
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
							), '[]')
                        ) AS additionalBatches,
                        -- Primary batch metadata
                        mam.Enrollment_Type AS enrollmentType,
                        mam.Participant_Mode AS participantMode,
                        mam.Webhook_Response AS webhookResponse,
                        ma.Audience_Batch_Id AS batchId,
                        NULL AS viewSource
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
                )
            ELSE NULL
        END
    ) as audienceMeta,
    ma.Completion_Due_Date AS moduleDate,
    ma.Enrollment_Type AS enrollmentType,
    mdv.Discoverability_Settings AS discoverabilityData,
    -- Build participationLog JSON (primary + additional batches)
    (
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
                        ISNULL((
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
                        ), '[]')
                    ) AS additionalParticipationLogs,
                    -- Primary batch
                    NULL AS userName,
                    ma.Audience_Batch_Id AS batchId,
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
                            AND ISNULL(mspl.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
                        FOR JSON PATH, INCLUDE_NULL_VALUES
                    ), '[]') AS sessionParticipationLog,
                    mpl.Is_By_QR_Code AS isByQrCode,
                    mpl.Scanned_On AS scannedOn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
            )
        ELSE NULL
      END
    ) as participationLog,
    s.Skill_ID AS skillId,
    s.Skill_Name AS skillName,
    m.Module_Cost AS moduleCost
FROM
    Module_Audiences ma
    INNER JOIN (
        SELECT
            value
        FROM
            OPENJSON(@userIds)
    ) tblUsers ON tblUsers.value = ma.User_Id
    INNER JOIN Modules m ON m.Module_ID = ma.Module_ID
    INNER JOIN Skills s ON s.Skill_ID = m.Skill_ID
    INNER JOIN Modules_Discoverability_View mdv ON mdv.Module_Id = m.Module_ID
    INNER JOIN Users u ON u.User_Id = ma.User_Id
    LEFT JOIN Module_Batches mb ON mb.Module_Id = m.Module_ID
    AND m.Module_Type = @classroom
    LEFT JOIN dbo.Module_Participation_Log mpl 
        ON mpl.Module_Id = ma.Module_Id 
        AND mpl.User_Id = ma.User_Id 
        AND ISNULL(mpl.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
    LEFT JOIN dbo.Module_Audience_Metadata mam 
        ON mam.Module_Id = ma.Module_Id 
        AND mam.User_Id = ma.User_Id 
        AND ISNULL(mam.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
WHERE
    (
        m.Module_Type IN (@classroom, @live)
        OR m.Module_State IN (@published, @rePublished)
    )
    AND (
        @isFilter = 0
        OR (
            @isFilter = 1
            AND (
                CASE
                    WHEN m.Module_Type = @classroom
                    THEN 
                        CASE 
                            WHEN Batch_Start_Date BETWEEN @startdate AND @enddate 
                                OR Batch_End_Date BETWEEN @startdate AND @enddate 
                            THEN 1 
                            ELSE 0 
                        END
                    WHEN M.Module_Type = @live
                    THEN 
                        CASE 
                            WHEN ISJSON(m.Module_Metadata) > 0 
                                AND JSON_VALUE(m.Module_Metadata, '$.scheduledDate') BETWEEN @startdate AND @enddate 
                            THEN 1 
                            ELSE 0 
                        END
                    ELSE CASE
                        WHEN ma.Completion_Due_Date BETWEEN @startdate
                        AND @enddate THEN 1
                        ELSE 0
                    END
                END
            ) = 1
        )
    )