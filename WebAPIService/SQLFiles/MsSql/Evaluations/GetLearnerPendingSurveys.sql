-- DECLARE @userId INT = 4

SELECT 
    m.Module_Id AS moduleId,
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
        END,
        ''  -- Return empty string if no audience metadata exists
    ) as audienceMeta,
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
                        (	-- AdditionalParticipationLogs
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
        END, 
        ''  -- Return empty string if no participation data exists
    ) as participationLog,
    m.Module_Name AS moduleName,
    ma.Is_Complete AS isCompleted,
    m.Module_Type AS moduleType,
    ma.Completed_On AS completedOn,
    mb.Batch_Id AS batchId,
    mb.Batch_Status AS batchStatus,
    mb.Batch_Name AS batchName,
    CASE 
        WHEN (m.Module_Metadata IS NOT NULL AND m.Module_Metadata <> '' AND ISJSON(m.Module_Metadata) = 1) 
        THEN JSON_VALUE(m.Module_Metadata,'$.surveyId')
        ELSE '' 
    END AS surveyId
FROM 
    Module_Audiences ma
INNER JOIN 
    Modules m ON ma.Module_Id = m.Module_Id -- AND M.Module_ID = 17438 and ma.User_Id = @userId
LEFT JOIN 
    Module_Batches mb ON m.Module_Id = mb.Module_Id 
LEFT JOIN Module_Participation_Log mpl 
    ON mpl.Module_Id = ma.Module_Id 
    AND mpl.User_Id = ma.User_Id 
    AND ISNULL(mpl.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
LEFT JOIN dbo.Module_Audience_Metadata mam 
    ON mam.Module_Id = ma.Module_Id 
    AND mam.User_Id = ma.User_Id 
    AND ISNULL(mam.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
WHERE 
    ma.User_Id = @userId 
    AND m.Module_Type IN (2, 4) --selfpaced, ILT
     --Check for valid surveyId in module metadata
    AND (
        m.Module_Metadata IS NOT NULL 
        AND m.Module_Metadata <> '' 
        AND ISJSON(m.Module_Metadata) = 1 
        AND JSON_VALUE(m.Module_Metadata,'$.surveyId') IS NOT NULL 
        AND JSON_VALUE(m.Module_Metadata,'$.surveyId') <> ''
    )
    AND (
        mam.Webhook_Response IS NULL 
        OR mam.Webhook_Response = ''
    )
    -- Apply completion status logic based on module type
    AND (
        (m.Module_Type = 2 AND ma.Is_Complete = 1) 
        OR (m.Module_Type = 4 AND mb.Batch_Status = 3)
    );