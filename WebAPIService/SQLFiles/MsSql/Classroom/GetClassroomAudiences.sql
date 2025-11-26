SELECT
    ma.Module_ID AS moduleId,
    ma.User_Id AS userId,
    ma.Is_Complete AS isCompleted,

    -- Build participationLog JSON (primary + additional batches)
    (
        SELECT
            ISNULL((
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
                          AND mspl.Batch_Id = mpl.Batch_Id
                        FOR JSON PATH, INCLUDE_NULL_VALUES
                    ), N'[]') AS sessionParticipationLog,
                    mpl.Is_By_QR_Code AS isByQrCode,
                    mpl.Scanned_On AS scannedOn
                FROM dbo.Module_Participation_Log mpl
                WHERE mpl.Module_Id = ma.Module_Id
                  AND mpl.User_Id = ma.User_Id
                  AND mpl.Batch_Id <> ma.Audience_Batch_Id
                FOR JSON PATH, INCLUDE_NULL_VALUES
            ), N'[]') AS additionalParticipationLogs,

            -- Primary batch
            NULL AS userName,
            ma.Audience_Batch_Id AS batchId,
            mpl1.Attendance AS attendance,
            mpl1.Comments AS comments,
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
                  AND mspl.Batch_Id = ma.Audience_Batch_Id
                FOR JSON PATH, INCLUDE_NULL_VALUES
            ), N'[]') AS sessionParticipationLog,
            mpl1.Is_By_QR_Code AS isByQrCode,
            mpl1.Scanned_On AS scannedOn
        FROM dbo.Module_Participation_Log mpl1
        WHERE mpl1.Module_Id = ma.Module_Id
          AND mpl1.User_Id = ma.User_Id
          AND mpl1.Batch_Id = ma.Audience_Batch_Id
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
    ) AS participationLog,

    ma.Completion_Percentage AS completionPercentage,
    ma.Started_On AS startedOn,
    ma.Completed_On AS completedOn,

    -- Build audienceMeta JSON (primary + additional batches)
    (
        SELECT
            ISNULL((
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
                  AND mam.Batch_Id <> ma.Audience_Batch_Id
                FOR JSON PATH, INCLUDE_NULL_VALUES
            ), N'[]') AS additionalBatches,

            -- Primary batch metadata
            mam1.Enrollment_Type AS enrollmentType,
            mam1.Participant_Mode AS participantMode,
            mam1.Webhook_Response AS webhookResponse,
            mam1.Batch_Id AS batchId,
            NULL AS viewSource
        FROM dbo.Module_Audience_Metadata mam1
        WHERE mam1.Module_Id = ma.Module_Id
          AND mam1.User_Id = ma.User_Id
          AND mam1.Batch_Id = ma.Audience_Batch_Id
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
    ) AS audienceMeta,

    m.Module_Metadata AS moduleMeta,
    m.Skill_ID AS skillId
FROM 
    dbo.Module_Audiences ma
JOIN dbo.Modules m 
    ON ma.Module_Id = m.Module_Id
WHERE EXISTS (
    SELECT 1
    FROM dbo.Module_Audience_Metadata mam
    WHERE mam.Module_Id = ma.Module_Id
      AND mam.User_Id = ma.User_Id
      AND mam.Batch_Id = @batchId
)
AND ma.Module_Id = @moduleId;
