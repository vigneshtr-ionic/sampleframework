CREATE VIEW classroom_module_users AS  SELECT ma.module_id,
    ma.user_id,
    mbv.batchid AS batch_id,
        CASE
            WHEN (ma.audience_metadata IS JSON) THEN mbv.participantmode
            ELSE 0
        END AS batch_user_status,
        CASE
            WHEN (mb.Batch_MetaData IS JSON) AND ((mb.Batch_MetaData::JSON ->> 'isNominationBatch')::boolean = true) THEN '-'::text --No attendence logic is there for nomination batch so '-'
            WHEN ((ma.participation_log IS JSON) AND (mpv.attendance = 0)) THEN 'present'::text
            WHEN ((((ma.participation_log IS JSON) AND ((ma.participation_log -> 'sessionParticipationLog'::text) IS NULL)) OR ((ma.participation_log ->> 'sessionParticipationLog'::text) = '[]'::text)) AND (mpv.attendance = 0)) THEN 'present'::text
            WHEN ((ma.participation_log IS JSON) AND (( SELECT ((((application_settings.setting_value)::json -> 'classroomModuleConfig'::text) ->> 'considerAllSessionAttendanceForBatchCompletion'::text))::boolean AS bool
               FROM application_settings
              WHERE (application_settings.setting_id = 44)) = true) AND (((ma.participation_log -> 'sessionParticipationLog'::text) IS NOT NULL) OR ((ma.participation_log ->> 'sessionParticipationLog'::text) <> '[]'::text)) AND (EXISTS ( SELECT msv_1.attendance
               FROM modules_session_view msv_1
              WHERE ((msv_1.attendance = 0) AND (msv_1.id = ma.id))))) THEN 'present'::text
            WHEN ((ma.participation_log IS JSON) AND (( SELECT ((((application_settings.setting_value)::json -> 'classroomModuleConfig'::text) ->> 'considerAllSessionAttendanceForBatchCompletion'::text))::boolean AS bool
               FROM application_settings
              WHERE (application_settings.setting_id = 44)) = true) AND (((ma.participation_log -> 'sessionParticipationLog'::text) IS NOT NULL) OR ((ma.participation_log ->> 'sessionParticipationLog'::text) <> '[]'::text)) AND (0 = ALL ( SELECT msv_1.attendance
               FROM modules_session_view msv_1
              WHERE (msv_1.module_id = ma.module_id)))) THEN 'present'::text
            ELSE 'absent'::text
        END AS attendance_status,
    msv.comments,
    ( SELECT count(1) AS totalsessions
           FROM batch_sessions
          WHERE ((batch_sessions.module_id = ma.module_id) AND (batch_sessions.batch_id = mb.batch_id))
          GROUP BY batch_sessions.module_id, batch_sessions.batch_id
        UNION
         SELECT NULL::bigint AS totalsessions
          WHERE (NOT (EXISTS ( SELECT count(1) AS totalsessions
                   FROM batch_sessions
                  WHERE ((batch_sessions.module_id = ma.module_id) AND (batch_sessions.batch_id = mb.batch_id))
                  GROUP BY batch_sessions.module_id, batch_sessions.batch_id)))) AS totalsessions,
    ( SELECT count(msv_1.attendance) AS count
           FROM modules_session_view msv_1
          WHERE ((ma.id = msv_1.id) AND (msv_1.attendance = 0))
          GROUP BY msv_1.module_id) AS sessionsattended,
    (ma.participation_log ->> 'sessionParticipationLog'::text) AS sessionparticipationlog,
    ma.published_on AS enrolledon,
        CASE
            WHEN (EXISTS ( SELECT evaluations.evaluation_id,
                evaluations.evaluation_name,
                evaluations.status,
                evaluations.evaluation_type,
                evaluations.evaluation_entity_id,
                evaluations.evaluation_sub_entity_id,
                evaluations.evaluation_recurrence,
                evaluations.typeformid,
                evaluations.created_on,
                evaluations.updated_on,
                evaluations.is_mandatory,
                evaluations.start_date,
                evaluations.end_date,
                evaluations.targeted_at,
                evaluations.target_criteria,
                evaluations.is_anonymous,
                evaluations.description,
                evaluations.locale_text,
                evaluations.is_scoring_enabled,
                evaluations.is_question_attachement_allowed,
                evaluations.is_response_attachement_allowed
               FROM evaluations
              WHERE (evaluations.evaluation_entity_id = ma.module_id)
             LIMIT 1)) THEN 1
            ELSE 0
        END AS issurveyavailable,
        CASE
            WHEN (EXISTS ( SELECT evaluation_audiences.evaluation_audience_id,
                evaluation_audiences.evaluation_id,
                evaluation_audiences.evaluation_run_id,
                evaluation_audiences.evaluator_user_id,
                evaluation_audiences.evaluatee_user_id,
                evaluation_audiences.evaluation_category,
                evaluation_audiences.evaluation_status,
                evaluation_audiences.updated_on,
                evaluation_audiences.evaluation_end_date,
                evaluation_audiences.feedback_skills_score,
                evaluation_audiences.started_on,
                evaluation_audiences.responded_language,
                evaluation_runs.evaluation_run_id,
                evaluation_runs.evaluation_id,
                evaluation_runs.evaluation_run_entity_id,
                evaluation_runs.evaluation_run_description,
                evaluation_runs.evaluation_run_type,
                evaluation_runs.evaluation_run_launch_date,
                evaluation_runs.audience_count,
                evaluation_runs.audience_completed,
                evaluation_runs.updated_on,
                evaluation_runs.administred_to,
                evaluation_runs.user_attributes,
                evaluation_runs.locale_text,
                evaluation_runs.evaluation_end_date
               FROM (evaluation_audiences
                 JOIN evaluation_runs ON (((evaluation_audiences.evaluation_id = evaluation_runs.evaluation_id) AND (evaluation_audiences.evaluation_run_id = evaluation_runs.evaluation_run_id))))
              WHERE ((evaluation_audiences.evaluation_id = ( SELECT evaluations.evaluation_id
                       FROM evaluations
                      WHERE (evaluations.evaluation_entity_id = ma.module_id)
                     LIMIT 1)) AND (evaluation_runs.evaluation_run_entity_id = mb.batch_id) AND (evaluation_audiences.evaluator_user_id = ma.user_id) AND (evaluation_audiences.evaluation_status = 1))
             LIMIT 1)) THEN 1
            ELSE 0
        END AS issurveyattended,
    mb.batch_status AS batchstatus
   FROM ((((module_audiences ma
     JOIN modules_batches_view mbv ON ((ma.id = mbv.id)))
     LEFT JOIN modules_session_view msv ON ((msv.id = ma.id)))
     LEFT JOIN module_batches mb ON ((mb.batch_id = mbv.batchid)))
     LEFT JOIN modules_participation_view mpv ON ((mpv.id = ma.id)));