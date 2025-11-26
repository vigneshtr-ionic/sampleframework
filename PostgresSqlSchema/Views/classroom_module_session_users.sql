CREATE VIEW classroom_module_session_users AS  SELECT ma.module_id,
    ma.user_id,
    mbv.batchid,
        CASE
            WHEN (ma.audience_metadata IS JSON) THEN mbv.participantmode
            ELSE 0
        END AS batch_user_status,
    participation.attendance AS attendance_status,
    participation.comments,
    participation.sessionid,
    bs.session_name,
    bs.session_start_date,
    bs.session_end_date,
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
                     LIMIT 1)) AND (evaluation_runs.evaluation_run_entity_id = mbv.batchid) AND (evaluation_audiences.evaluator_user_id = ma.user_id) AND (evaluation_audiences.evaluation_status = 1))
             LIMIT 1)) THEN 1
            ELSE 0
        END AS issurveyattended,
    mb.batch_status AS batchstatus
   FROM (((((module_audiences ma
     JOIN modules_batches_view mbv ON ((ma.id = mbv.id)))
     JOIN ( SELECT modules_session_view.module_id,
            modules_session_view.batchid,
            modules_session_view.attendance,
            modules_session_view.comments,
            modules_session_view.sessionid
           FROM modules_session_view
        UNION
         SELECT modules_participation_view.module_id,
            modules_participation_view.batchid,
            modules_participation_view.attendance,
            modules_participation_view.comments,
            NULL::integer AS sessionid
           FROM modules_participation_view) participation ON ((participation.module_id = ma.module_id)))
     LEFT JOIN module_batches mb ON ((mbv.batchid = mb.batch_id)))
     JOIN modules module ON ((module.module_id = ma.module_id)))
     LEFT JOIN batch_sessions bs ON ((participation.sessionid = bs.module_sessionrecord_id)));