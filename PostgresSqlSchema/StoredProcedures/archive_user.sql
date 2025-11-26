CREATE OR REPLACE PROCEDURE public.archive_user(IN par_userid integer)
 LANGUAGE plpgsql
AS $procedure$
/* -- end of script 5 */
declare
    var_now timestamp without time zone default timezone('utc', current_timestamp(6));
begin
    begin
        /*
        [7807 - severity critical - postgresql does not support explicit transaction management commands such as begin tran, save tran in functions. convert your source code manually.]
        begin transaction
        */
        insert into public.module_audiences_archive (module_id, user_id, completion_due_date, published_on, is_complete, completed_on, updated_on, is_replay_accessible, participant_duration, participation_log, audience_metadata, completion_percentage, cumulative_time_spent, enrollment_type, archived_on, started_on, last_accessed_on, average_score, archival_type)
        select
            module_audiences.module_id, module_audiences.user_id, completion_due_date, published_on, is_complete, completed_on, updated_on, is_replay_accessible, participant_duration, participation_log, audience_metadata, completion_percentage, cumulative_time_spent, enrollment_type, var_now, started_on, last_accessed_on, average_score, 2
            /* module-archival */
            from public.module_audiences
            where user_id = par_userid;
        /* participant_activity_engagement_analytics */
        insert into public.participant_activity_engagement_analytics_archive (participant_id, participant_session_id, activity_id, activity_engagement_metadata, activity_current_engagement_metadata, updated_on, archived_on)
        select
            participant_id, participant_session_id, participant_activity_engagement_analytics.activity_id, activity_engagement_metadata, activity_current_engagement_metadata, updated_on, var_now
            from public.participant_activity_engagement_analytics
            where participant_id = par_userid;
        delete from public.participant_activity_engagement_analytics
            where participant_id = par_userid;
        /* learner_activity_completion */
        insert into public.learner_activity_completion_archive (activity_id, user_id, completion_metadata, is_complete, completed_on, cumulative_time_spent, updated_on, archived_on)
        select
            learner_activity_completion.activity_id, learner_activity_completion.user_id, completion_metadata, is_complete, completed_on, cumulative_time_spent, updated_on, var_now
            from public.learner_activity_completion
            where user_id = par_userid;
        delete from public.learner_activity_completion
            where user_id = par_userid;
        /* learner_activity_analytics */
        insert into public.learner_activity_analytics_archive (analytics_id, user_id, activity_id, start_time, end_time, meta_data, is_accessed_online, updated_on, archived_on)
        select
            analytics_id, learner_activity_analytics.user_id, learner_activity_analytics.activity_id, start_time, end_time, meta_data, is_accessed_online, updated_on, var_now
            from public.learner_activity_analytics
            where user_id = par_userid;
        delete from public.learner_activity_analytics
            where user_id = par_userid;
        /* learner_module_summary */
        insert into public.learner_module_summary_archive (module_id, user_id, completed_activities, updated_on, archived_on)
        select
            learner_module_summary.module_id, learner_module_summary.user_id, completed_activities, updated_on, var_now
            from public.learner_module_summary
            where user_id = par_userid;
        delete from public.learner_module_summary
            where user_id = par_userid;
        /* quiz_participants */
        insert into public.quiz_participants_archive (quiz_id, participant_user_id, participant_status, updated_on, archived_on, timespent, meta_data)
        select
            quiz_id, participant_user_id, participant_status, updated_on, var_now, timespent, meta_data
            from public.quiz_participants
            where participant_user_id = par_userid;
        delete from public.quiz_participants
            where participant_user_id = par_userid;
        /* quiz_participant_answers */
        insert into public.quiz_participant_answers_archive (quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, updated_on, archived_on, participant_answer_data)
        select
            quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, updated_on, var_now, participant_answer_data
            from public.quiz_participant_answers
            where participant_user_id = par_userid;
        delete from public.quiz_participant_answers
            where participant_user_id = par_userid;
        /* quiz_participants_past_attempts */
        insert into public.quiz_participants_past_attempts_archive (quiz_id, participant_user_id, participant_status, updated_on, archived_on, timespent, attempt_number)
        select
            quiz_id, participant_user_id, participant_status, updated_on, var_now, timespent, attempt_number
            from public.quiz_participants_past_attempts
            where participant_user_id = par_userid;
        delete from public.quiz_participants_past_attempts
            where participant_user_id = par_userid;
        /* quiz_participant_answers_past_attempts */
        insert into public.quiz_participant_answers_past_attempts_archive (quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, updated_on, archived_on, attempt_number, participant_answer_data)
        select
            quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, updated_on, var_now, attempt_number, participant_answer_data
            from public.quiz_participant_answers_past_attempts
            where participant_user_id = par_userid;
        delete from public.quiz_participant_answers_past_attempts
            where participant_user_id = par_userid;
        /* question_user_responses */
        insert into public.question_user_responses_archive (question_id, user_id, user_response, user_response_metadata, updated_on, archived_on)
        select
            question_user_responses.question_id, question_user_responses.user_id, user_response, user_response_metadata, question_user_responses.updated_on, var_now
            from public.question_user_responses
            where question_user_responses.user_id = par_userid;
        delete from public.question_user_responses
            where question_user_responses.user_id = par_userid;
        /* assignment_participants */
        insert into public.assignment_participants_archive (assignment_id, participant_user_id, participant_status, submitted_on, timespent, updated_on, archived_on)
        select
            assignment_id, participant_user_id, participant_status, submitted_on, timespent, updated_on, var_now
            from public.assignment_participants
            where participant_user_id = par_userid;
        delete from public.assignment_participants
            where participant_user_id = par_userid;
        /* user_certificates */
        insert into public.user_certificates_archive (user_certificate_id, user_id, certificate_type, certificate_entity_id, certificate_image_url, issuing_authority, course_accreditation_name, issued_on, valid_until, updated_on, archived_on, metadata, certificate_pdf_url)
        select
            user_certificate_id, user_certificates.user_id, certificate_type, certificate_entity_id, certificate_image_url, issuing_authority, course_accreditation_name, issued_on, valid_until, updated_on, var_now, metadata, certificate_pdf_url
            from public.user_certificates
            where user_id = par_userid;
        delete from public.user_certificates
            where user_id = par_userid;
        delete from public.module_audiences as ma
            where user_id = par_userid;
        insert into public.journey_user_module_sequencing_archive (journey_module_key, journey_id, user_id, module_start_date, module_end_date, updated_on, metadata, archived_on)
        select
            journey_user_module_sequencing.journey_module_key, journey_user_module_sequencing.journey_id, user_id, module_start_date, module_end_date, journey_user_module_sequencing.updated_on, metadata, var_now
            from public.journey_user_module_sequencing
            where user_id = par_userid;
        delete from public.journey_user_module_sequencing as jums
            where user_id = par_userid;
        insert into public.activity_view_log_archive (activity_id, user_id, allowed_view_count, updated_on, archived_on)
        select
            activity_view_log.activity_id, user_id, allowed_view_count, updated_on, var_now
            from public.activity_view_log
            where user_id = par_userid;
        delete from public.activity_view_log
            where user_id = par_userid;
        /* leaderboard log -- */
        insert into public.leaderboard_log_archive (user_id, event_identifier, event_date, event_entity_id, points_earned, points_metadata, updated_on, skill_id, archived_on)
        select
            user_id, event_identifier, event_date, event_entity_id, points_earned, points_metadata, updated_on, skill_id, var_now
            from public.leaderboard_log
            where user_id = par_userid;
        delete from public.leaderboard_log
            where user_id = par_userid;
        insert into public.user_meta_data_archive (user_id, field_id, field_value, updated_on, archived_on)
        select
            user_id, field_id, field_value, updated_on, var_now
            from public.user_meta_data
            where user_id = par_userid;
        delete from public.user_meta_data
            where user_id = par_userid;
        insert into public.skill_users_mapping_archive (skill_id, user_id, user_context_id, is_user_self_enrolled, updated_on, skill_user_role_name, current_competency_level, current_skill_score, previous_skill_score, skill_score_updated_on, archived_on)
        select
            skill_id, user_id, user_context_id, is_user_self_enrolled, updated_on, skill_user_role_name, current_competency_level, current_skill_score, previous_skill_score, skill_score_updated_on, var_now
            from public.skill_users_mapping
            where user_id = par_userid;
        delete from public.skill_users_mapping
            where user_id = par_userid;
        insert into public.journey_user_summary_archive (journey_id, user_id, learning_items_assigned, learning_items_completed, learning_items_count, is_complete, archived_on)
        select
            journey_id, user_id, learning_items_assigned, learning_items_completed, learning_items_count, is_complete, var_now
            from public.journey_user_summary
            where user_id = par_userid;
        delete from public.journey_user_summary
            where user_id = par_userid;
        delete from public.udf_summary
            where user_id = par_userid;
        update public.users
        set is_archived = 1, updated_on = timezone('utc', current_timestamp(6))
            where user_id = par_userid;
        /*
        [7615 - severity critical - your code ends a transaction inside a block with exception handlers. revise your code to move transaction control to the application side and try again.]
        commit transaction;
        */
        exception
            when others then
                /*
                [7811 - severity critical - postgresql doesn't support the @@trancount function. review the converted code to make sure that the user-defined function produces the same results as the source code.]
                if @@trancount > 0
                            rollback transaction;
                */
                raise;
    end;
end;
$procedure$
;