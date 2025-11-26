SELECT
    (
        SELECT
            ma.module_id,
            ma.User_Id,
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
            ) as Audience_Metadata,
            ma.Updated_On,
            ma.Is_Complete,
            ma.Completed_On,
            ma.Completion_Percentage,
            ma.Started_On,
            ma.Cumulative_Time_Spent,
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
            ) as Participation_Log
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
    ) audienceRecord,
    u.user_Id,
    u.email,
    u.first_name,
    u.last_name,
    m.module_name,
    m.Module_Description,
    s.Skill_name
FROM
    Module_Audiences ma
    JOIN Modules m ON m.module_Id = ma.module_id
    JOIN Skills s ON s.skill_id = m.skill_id
    JOIN users u ON u.user_id = ma.user_id
    LEFT JOIN dbo.Module_Participation_Log mpl 
        ON mpl.Module_Id = ma.Module_Id 
        AND mpl.User_Id = ma.User_Id 
        AND ISNULL(mpl.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
    LEFT JOIN dbo.Module_Audience_Metadata mam 
        ON mam.Module_Id = ma.Module_Id 
        AND mam.User_Id = ma.User_Id 
        AND ISNULL(mam.Batch_Id, 0) = ISNULL(ma.Audience_Batch_Id, 0)
WHERE
    ma.module_id = @moduleId