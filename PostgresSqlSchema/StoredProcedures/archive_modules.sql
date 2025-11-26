CREATE OR REPLACE PROCEDURE public.archive_modules(IN par_moduleidsjson text, IN par_adminuserid integer)
 LANGUAGE plpgsql
AS $procedure$
/* add the parameters for the stored procedure here */
declare
    var_now timestamp without time zone default timezone('utc', current_timestamp(6));
    var_error text default null;
    error_catch$error_number text;
    error_catch$error_severity text;
    error_catch$error_state text;
    error_catch$error_line text;
    error_catch$error_procedure text;
    error_catch$error_message text;
begin
    create temporary table t$tblinputmoduleids
    (module_id integer);
    create temporary table t$tblmoduleaudiences
    (module_id integer,
        user_id integer);
    create temporary table t$tblleaderboardpoints
    (user_id integer,
        points numeric(18, 2));
    create temporary table t$tblmoduleactivities
    (module_id integer,
        activity_id integer,
        activity_type_id integer);
    create temporary table t$assignmentidstoremovenotifications
    (assignment_id integer);
    create temporary table t$journeydetails
    (user_id integer,
        journey_id integer);
    create temporary table t$tbljourneymodulecounts
    (journeyid integer,
        modulecount integer);
    create temporary table t$tmpjourneymodule
    (userid integer,
        journeyid integer,
        moduleid integer,
        iscomplete numeric(1, 0));
    
    
    insert into t$tblinputmoduleids
    		select distinct value1::int from json_array_elements_text (@moduleidsjson) as value1
    		inner join modules on modules.module_id = value1::int;
    
    insert into t$journeydetails
    select distinct
        journey_modules.journey_id, user_id
        from public.journey_modules
        join public.journey_users
            on journey_users.journey_id = journey_modules.journey_id
        inner join t$tblinputmoduleids
            on t$tblinputmoduleids.module_id = journey_modules.module_id;
    insert into t$tbljourneymodulecounts
    select
        journey_modules.journey_id, count(module_id)
        from public.journey_modules
        join t$journeydetails
            on journey_modules.journey_id = t$journeydetails.journey_id
        group by journey_modules.journey_id;
    insert into t$tmpjourneymodule
    select
        ma.user_id, jm.journey_id, jm.module_id, ma.is_complete
        from public.journey_modules as jm
        inner join public.module_audiences as ma
            on jm.module_id = ma.module_id
        inner join t$journeydetails
            on jm.journey_id = t$journeydetails.journey_id;

    if exists (select
        1
        from t$tblinputmoduleids) then
        begin
            /*
            [7807 - severity critical - postgresql does not support explicit transaction management commands such as begin tran, save tran in functions. convert your source code manually.]
            begin transaction
            */
            /* activities of the module */
            insert into t$tblmoduleactivities (module_id, activity_id, activity_type_id)
            select distinct
                module_activities_mapping.module_id, activities.activity_id, activities.activity_type_id
                from public.activities
                inner join public.module_activities_mapping
                    on activities.activity_id = module_activities_mapping.activity_id
                inner join t$tblinputmoduleids
                    on module_activities_mapping.module_id = t$tblinputmoduleids.module_id;
            insert into t$assignmentidstoremovenotifications (assignment_id)
            select distinct
                t$tblmoduleactivities.activity_id
                from t$tblmoduleactivities
                where t$tblmoduleactivities.activity_type_id = 2;
            /* activity type id 2 is for assignment */
            insert into t$tblmoduleaudiences
            select
                module_audiences.module_id, user_id
                from public.module_audiences
                inner join t$tblinputmoduleids
                    on module_audiences.module_id = t$tblinputmoduleids.module_id;
            insert into public.module_audiences_archive (module_id, user_id, completion_due_date, published_on, is_complete, completed_on, updated_on, is_replay_accessible, participant_duration, participation_log, audience_metadata, completion_percentage, cumulative_time_spent, enrollment_type, archived_on, started_on, last_accessed_on, average_score, archival_type)
            select
                module_audiences.module_id, module_audiences.user_id, completion_due_date, published_on, is_complete, completed_on, updated_on, is_replay_accessible, participant_duration, participation_log, audience_metadata, completion_percentage, cumulative_time_spent, enrollment_type, var_now, started_on, last_accessed_on, average_score, 2
                /* module-archival */
                from public.module_audiences
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = module_audiences.module_id;
            /* removing module usage entries for users */
            /* tables to remove records */
            /* 1. participant_activity_engagement_analytics */
            insert into public.participant_activity_engagement_analytics_archive (participant_id, participant_session_id, activity_id, activity_engagement_metadata, activity_current_engagement_metadata, updated_on, archived_on)
            select
                participant_id, participant_session_id, participant_activity_engagement_analytics.activity_id, activity_engagement_metadata, activity_current_engagement_metadata, updated_on, var_now
                from public.participant_activity_engagement_analytics
                inner join t$tblmoduleactivities
                    on participant_activity_engagement_analytics.activity_id = t$tblmoduleactivities.activity_id;
            delete from public.participant_activity_engagement_analytics
            using t$tblmoduleactivities
                where participant_activity_engagement_analytics.activity_id = t$tblmoduleactivities.activity_id;
            /* 2. learner_activity_completion */
            insert into public.learner_activity_completion_archive (activity_id, user_id, completion_metadata, is_complete, completed_on, cumulative_time_spent, updated_on, archived_on)
            select
                learner_activity_completion.activity_id, learner_activity_completion.user_id, completion_metadata, is_complete, completed_on, cumulative_time_spent, updated_on, var_now
                from public.learner_activity_completion
                inner join t$tblmoduleactivities
                    on learner_activity_completion.activity_id = t$tblmoduleactivities.activity_id;
            delete from public.learner_activity_completion
            using t$tblmoduleactivities
                where learner_activity_completion.activity_id = t$tblmoduleactivities.activity_id;
            /* 3. learner_activity_analytics */
            insert into public.learner_activity_analytics_archive (analytics_id, user_id, activity_id, start_time, end_time, meta_data, updated_on, is_accessed_online, archived_on)
            select
                analytics_id, learner_activity_analytics.user_id, learner_activity_analytics.activity_id, start_time, end_time, meta_data, updated_on, is_accessed_online, var_now
                from public.learner_activity_analytics
                inner join t$tblmoduleactivities
                    on learner_activity_analytics.activity_id = t$tblmoduleactivities.activity_id;
            delete from public.learner_activity_analytics
            using t$tblmoduleactivities
                where learner_activity_analytics.activity_id = t$tblmoduleactivities.activity_id;
            /* 4. learner_module_summary */
            insert into public.learner_module_summary_archive (module_id, user_id, completed_activities, updated_on, archived_on)
            select
                learner_module_summary.module_id, learner_module_summary.user_id, completed_activities, updated_on, var_now
                from public.learner_module_summary
                inner join t$tblinputmoduleids
                    on learner_module_summary.module_id = t$tblinputmoduleids.module_id;
            delete from public.learner_module_summary
            using t$tblinputmoduleids
                where learner_module_summary.module_id = t$tblinputmoduleids.module_id;
            /* 5. quiz_participants */
            insert into public.quiz_participants_archive (quiz_id, participant_user_id, participant_status, updated_on, archived_on, timespent, meta_data)
            select
                quiz_id, participant_user_id, participant_status, updated_on, var_now, timespent, meta_data
                from public.quiz_participants
                inner join t$tblmoduleactivities
                    on quiz_participants.quiz_id = t$tblmoduleactivities.activity_id
                where t$tblmoduleactivities.activity_type_id = 3;
            /* activity type id 3 is for quiz */
            delete from public.quiz_participants
            using t$tblmoduleactivities
                where t$tblmoduleactivities.activity_type_id = 3 and quiz_participants.quiz_id = t$tblmoduleactivities.activity_id;
            /* activity type id 3 is for quiz */
            /* 6 quiz_participant_answers */
            insert into public.quiz_participant_answers_archive (quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, updated_on, archived_on, participant_answer_data)
            select
                quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, updated_on, var_now, participant_answer_data
                from public.quiz_participant_answers
                inner join t$tblmoduleactivities
                    on quiz_participant_answers.quiz_id = t$tblmoduleactivities.activity_id
                where t$tblmoduleactivities.activity_type_id = 3;
            /* activity type id 3 is for quiz */
            delete from public.quiz_participant_answers
            using t$tblmoduleactivities
                where t$tblmoduleactivities.activity_type_id = 3 and quiz_participant_answers.quiz_id = t$tblmoduleactivities.activity_id;
            /* activity type id 3 is for quiz */
            /* 7. quiz_participants_past_attempts */
            insert into public.quiz_participants_past_attempts_archive (quiz_id, participant_user_id, participant_status, updated_on, archived_on, timespent, attempt_number, identity_result_score, identity_result, identity_updated_by, identity_updated_on, modified_result)
            select
                quiz_id, participant_user_id, participant_status, updated_on, var_now, timespent, attempt_number, identity_result_score, identity_result, identity_updated_by, identity_updated_on, modified_result
                from public.quiz_participants_past_attempts
                inner join t$tblmoduleactivities
                    on quiz_participants_past_attempts.quiz_id = t$tblmoduleactivities.activity_id
                where t$tblmoduleactivities.activity_type_id = 3;
            /* activity type id 3 is for quiz */
            delete from public.quiz_participants_past_attempts
            using t$tblmoduleactivities
                where t$tblmoduleactivities.activity_type_id = 3 and quiz_participants_past_attempts.quiz_id = t$tblmoduleactivities.activity_id;
            /* activity type id 3 is for quiz */
            /* 8. quiz_participant_answers_past_attempts */
            insert into public.quiz_participant_answers_past_attempts_archive (quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, updated_on, archived_on, attempt_number, participant_answer_data)
            select
                quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, updated_on, var_now, attempt_number, participant_answer_data
                from public.quiz_participant_answers_past_attempts
                inner join t$tblmoduleactivities
                    on quiz_participant_answers_past_attempts.quiz_id = t$tblmoduleactivities.activity_id
                where t$tblmoduleactivities.activity_type_id = 3;
            /* activity type id 3 is for quiz */
            delete from public.quiz_participant_answers_past_attempts
            using t$tblmoduleactivities
                where t$tblmoduleactivities.activity_type_id = 3 and quiz_participant_answers_past_attempts.quiz_id = t$tblmoduleactivities.activity_id;
            /* activity type id 3 is for quiz */
            /* 9. question_user_responses --flahscard */
            insert into public.question_user_responses_archive (question_id, user_id, user_response, user_response_metadata, updated_on, archived_on)
            select
                question_user_responses.question_id, question_user_responses.user_id, user_response, user_response_metadata, question_user_responses.updated_on, var_now
                from public.question_user_responses
                inner join public.question_collection
                    on question_collection.question_id = question_user_responses.question_id and question_collection.question_context_type = 3
                inner join
                /* question_context_type 3 is for flashcard */
                t$tblmoduleactivities
                    on question_collection.question_context_id = t$tblmoduleactivities.activity_id
                where t$tblmoduleactivities.activity_type_id = 12;
            /* activity type id 12 is for flashcard */
            delete from public.question_user_responses
            using t$tblmoduleactivities, public.question_collection
                where t$tblmoduleactivities.activity_type_id = 12 and (question_collection.question_context_id = t$tblmoduleactivities.activity_id and (question_collection.question_id = question_user_responses.question_id and question_collection.question_context_type = 3));
            /* activity type id 12 is for flashcard */
            insert into public.file_attachment_pages_archive (attachment_id, page_sequence, page_url, page_size, updated_on, archived_on)
            select
                file_attachment_pages.attachment_id, page_sequence, page_url, page_size, file_attachment_pages.updated_on, var_now
                from public.file_attachment_pages
                inner join public.file_attachments
                    on file_attachments.attachment_id = file_attachment_pages.attachment_id and file_attachments.attachment_context_type in (4, 15)
                inner join
                /* attachment_contect_type for assignment_question_response is 4 and assignment_response_feedback is 15 */
                public.question_user_responses
                    on question_user_responses.question_id = file_attachments.attachment_context_id and (question_user_responses.user_id = file_attachments.uploaded_by or question_user_responses.user_id = file_attachments.uploaded_for)
                inner join public.question_collection
                    on question_collection.question_id = question_user_responses.question_id and question_collection.question_context_type = 2
                inner join
                /* question_context_type 2 is for assignment */
                t$tblmoduleactivities
                    on question_collection.question_context_id = t$tblmoduleactivities.activity_id and t$tblmoduleactivities.activity_type_id = 2;
            /* activity type id 2 is for assignment */
            delete from public.file_attachment_pages
            using t$tblmoduleactivities, public.question_collection, public.question_user_responses, public.file_attachments
                where question_collection.question_context_id = t$tblmoduleactivities.activity_id and t$tblmoduleactivities.activity_type_id = 2 and (question_collection.question_id = question_user_responses.question_id and question_collection.question_context_type = 2) and (question_user_responses.question_id = file_attachments.attachment_context_id and (question_user_responses.user_id = file_attachments.uploaded_by or question_user_responses.user_id = file_attachments.uploaded_for)) and (file_attachments.attachment_id = file_attachment_pages.attachment_id and file_attachments.attachment_context_type in (4, 15));
            /* activity type id 2 is for assignment */
            insert into public.file_attachments_archive (attachment_context_type, attachment_context_id, attachment_id, orginal_file_url, file_extn, attachment_metadata, is_downloadable, updated_on, archived_on, uploaded_by, uploaded_for)
            select
                attachment_context_type, attachment_context_id, attachment_id, orginal_file_url, file_extn, attachment_metadata, is_downloadable, question_user_responses.updated_on, var_now, uploaded_by, uploaded_for
                from public.file_attachments
                inner join public.question_user_responses
                    on question_user_responses.question_id = file_attachments.attachment_context_id and (question_user_responses.user_id = file_attachments.uploaded_by or question_user_responses.user_id = file_attachments.uploaded_for)
                inner join public.question_collection
                    on question_collection.question_id = question_user_responses.question_id and question_collection.question_context_type = 2
                inner join
                /* question_context_type 2 is for assignment */
                t$tblmoduleactivities
                    on question_collection.question_context_id = t$tblmoduleactivities.activity_id and t$tblmoduleactivities.activity_type_id = 2
                /* activity type id 2 is for assignment */
                where file_attachments.attachment_context_type in (4, 15);
            /* attachment_contect_type for assignment_question_response is 4 and assignment_response_feedback is 15 */
            delete from public.file_attachments
            using t$tblmoduleactivities, public.question_collection, public.question_user_responses
            /* activity type id 2 is for assignment */
                where file_attachments.attachment_context_type in (4, 15) and (question_collection.question_context_id = t$tblmoduleactivities.activity_id and t$tblmoduleactivities.activity_type_id = 2 and (question_collection.question_id = question_user_responses.question_id and question_collection.question_context_type = 2) and (question_user_responses.question_id = file_attachments.attachment_context_id and (question_user_responses.user_id = file_attachments.uploaded_by or question_user_responses.user_id = file_attachments.uploaded_for)));
            /* attachment_contect_type for assignment_question_response is 4 and assignment_response_feedback is 15 */
            /* 12. question_user_responses - assignment */
            insert into public.question_user_responses_archive (question_id, user_id, user_response, user_response_metadata, updated_on, archived_on)
            select
                question_user_responses.question_id, question_user_responses.user_id, user_response, user_response_metadata, question_user_responses.updated_on, var_now
                from public.question_user_responses
                inner join public.question_collection
                    on question_collection.question_id = question_user_responses.question_id and question_collection.question_context_type = 2
                inner join
                /* question_context_type 2 is for assignment */
                t$tblmoduleactivities
                    on question_collection.question_context_id = t$tblmoduleactivities.activity_id and t$tblmoduleactivities.activity_type_id = 2;
            /* activity type id 2 is for assignment */
            delete from public.question_user_responses
            using t$tblmoduleactivities, public.question_collection
                where question_collection.question_context_id = t$tblmoduleactivities.activity_id and t$tblmoduleactivities.activity_type_id = 2 and (question_collection.question_id = question_user_responses.question_id and question_collection.question_context_type = 2);
            /* activity type id 2 is for assignment */
            /* 13. assignment_participants */
            insert into public.assignment_participants_archive (assignment_id, participant_user_id, participant_status, submitted_on, timespent, updated_on, archived_on)
            select
                assignment_id, participant_user_id, participant_status, submitted_on, timespent, updated_on, var_now
                from public.assignment_participants
                inner join t$tblmoduleactivities
                    on t$tblmoduleactivities.activity_id = assignment_participants.assignment_id
                where t$tblmoduleactivities.activity_type_id = 2;
            /* activity type id 2 is for assignment */
            delete from public.assignment_participants
            using t$tblmoduleactivities
                where t$tblmoduleactivities.activity_type_id = 2 and t$tblmoduleactivities.activity_id = assignment_participants.assignment_id;
            /* activity type id 2 is for assignment */
            /* 14. question_user_responses - interactive_video */
            insert into public.question_user_responses_archive (question_id, user_id, user_response, user_response_metadata, updated_on, archived_on)
            select
                question_user_responses.question_id, question_user_responses.user_id, user_response, user_response_metadata, question_user_responses.updated_on, var_now
                from public.question_user_responses
                inner join public.question_collection
                    on question_collection.question_id = question_user_responses.question_id and question_collection.question_context_type = 1
                inner join
                /* question context type 1 is for interactive_video */
                t$tblmoduleactivities
                    on t$tblmoduleactivities.activity_id = question_collection.question_context_id
                where t$tblmoduleactivities.activity_type_id = 8;
            /* activity type id 8 is for video */
            delete from public.question_user_responses
            using t$tblmoduleactivities, public.question_collection
                where t$tblmoduleactivities.activity_type_id = 8 and (t$tblmoduleactivities.activity_id = question_collection.question_context_id and (question_collection.question_id = question_user_responses.question_id and question_collection.question_context_type = 1));
            /* activity type id 8 is for video */
            /* 16. user_certificates */
            insert into public.user_certificates_archive (user_certificate_id, user_id, certificate_type, certificate_entity_id, certificate_image_url, issuing_authority, course_accreditation_name, issued_on, valid_until, updated_on, archived_on, metadata, certificate_pdf_url)
            select
                user_certificate_id, user_certificates.user_id, certificate_type, certificate_entity_id, certificate_image_url, issuing_authority, course_accreditation_name, issued_on, valid_until, updated_on, var_now, metadata, certificate_pdf_url
                from public.user_certificates
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = user_certificates.certificate_entity_id
                where user_certificates.certificate_type = 1;
            /* certificate_type 1 is for internal_module */
            delete from public.user_certificates
            using t$tblinputmoduleids
                where user_certificates.certificate_type = 1 and t$tblinputmoduleids.module_id = user_certificates.certificate_entity_id;
            /* certificate_type 1 is for internal_module */
            delete from public.module_audiences as ma
            using t$tblinputmoduleids
                where t$tblinputmoduleids.module_id = ma.module_id;
            /* content -- */
            /* 17. module_tag_mapping */
            insert into public.module_tag_mapping_archive (tag_id, module_id, updated_on, archived_on)
            select
                tag_id, module_tag_mapping.module_id, updated_on, var_now
                from public.module_tag_mapping
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = module_tag_mapping.module_id;
            delete from public.module_tag_mapping as mtm
            using t$tblinputmoduleids
                where t$tblinputmoduleids.module_id = mtm.module_id;
            /* 18. module_user_defined_field_associations */
            insert into public.module_user_defined_field_associations_archive (module_id, field_id, list_item_id, updated_on, archived_on)
            select
                module_user_defined_field_associations.module_id, field_id, list_item_id, updated_on, var_now
                from public.module_user_defined_field_associations
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = module_user_defined_field_associations.module_id;
            delete from public.module_user_defined_field_associations as mudfa
            using t$tblinputmoduleids
                where t$tblinputmoduleids.module_id = mudfa.module_id;
            /* 19. */
            insert into public.module_prerequisites_archive (module_id, prerequesite_module_id, updated_on, archived_on)
            select
                module_prerequisites.module_id, prerequesite_module_id, updated_on, var_now
                from public.module_prerequisites
                inner join t$tblinputmoduleids
                    on (t$tblinputmoduleids.module_id = module_prerequisites.module_id or t$tblinputmoduleids.module_id = module_prerequisites.prerequesite_module_id);
            delete from public.module_prerequisites as mp
            using t$tblinputmoduleids
                where (t$tblinputmoduleids.module_id = mp.module_id or t$tblinputmoduleids.module_id = mp.prerequesite_module_id);
            /* 20. */
            insert into public.module_remedial_courses_archive (module_id, remedial_module_id, updated_on, archived_on)
            select
                module_remedial_courses.module_id, remedial_module_id, updated_on, var_now
                from public.module_remedial_courses
                inner join t$tblinputmoduleids
                    on (t$tblinputmoduleids.module_id = module_remedial_courses.module_id or t$tblinputmoduleids.module_id = module_remedial_courses.remedial_module_id);
            delete from public.module_remedial_courses as mrc
            using t$tblinputmoduleids
                where (t$tblinputmoduleids.module_id = mrc.module_id or t$tblinputmoduleids.module_id = mrc.remedial_module_id);
            /* 21. */
            insert into public.module_attribute_values_archive (module_id, attribute_id, attribute_value, updated_on, archived_on)
            select
                module_attribute_values.module_id, attribute_id, attribute_value, updated_on, var_now
                from public.module_attribute_values
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = module_attribute_values.module_id;
            delete from public.module_attribute_values as mav
            using t$tblinputmoduleids
                where t$tblinputmoduleids.module_id = mav.module_id;
            /* 22. */
            insert into public.module_batch_instructors_archive (module_id, batch_id, instructor_user_id, updated_on, instructor_rating, archived_on)
            select
                module_batch_instructors.module_id, batch_id, instructor_user_id, updated_on, instructor_rating, var_now
                from public.module_batch_instructors
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = module_batch_instructors.module_id;
            delete from public.module_batch_instructors as mbi
            using t$tblinputmoduleids
                where t$tblinputmoduleids.module_id = mbi.module_id;
            /* 23. */
            insert into public.batch_sessions_archive (module_id, module_sessionrecord_id, session_name, session_start_date, session_end_date, updated_on, batch_id, session_metadata, archived_on)
            select
                batch_sessions.module_id, module_sessionrecord_id, session_name, session_start_date, session_end_date, updated_on, batch_id, session_metadata, var_now
                from public.batch_sessions
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = batch_sessions.module_id;
            delete from public.batch_sessions as bs
            using t$tblinputmoduleids
                where t$tblinputmoduleids.module_id = bs.module_id;
            /* 24. */
            insert into public.module_nomination_invitees_archive (module_id, user_id, user_status, user_status_date, batch_id, archived_on)
            select
                module_nomination_invitees.module_id, user_id, user_status, user_status_date, batch_id, var_now
                from public.module_nomination_invitees
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = module_nomination_invitees.module_id;
            delete from public.module_nomination_invitees as mni
            using t$tblinputmoduleids
                where t$tblinputmoduleids.module_id = mni.module_id;
            /* 25. */
            insert into public.module_batches_archive (module_id, batch_id, batch_name, batch_start_date, batch_end_date, batch_metadata, batch_status, updated_on, created_by, created_on, archived_on)
            select
                module_batches.module_id, batch_id, batch_name, batch_start_date, batch_end_date, batch_metadata, batch_status, updated_on, created_by, created_on, var_now
                from public.module_batches
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = module_batches.module_id;
            delete from public.module_batches as mb
            using t$tblinputmoduleids
                where t$tblinputmoduleids.module_id = mb.module_id;
            /* 26. */
            insert into public.journey_user_module_sequencing_archive (journey_module_key, journey_id, user_id, module_start_date, module_end_date, updated_on, metadata, archived_on)
            select
                journey_user_module_sequencing.journey_module_key, journey_user_module_sequencing.journey_id, user_id, module_start_date, module_end_date, journey_user_module_sequencing.updated_on, metadata, var_now
                from public.journey_user_module_sequencing
                inner join public.journey_modules
                    on journey_user_module_sequencing.journey_id = journey_modules.journey_id
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = journey_modules.module_id;
            delete from public.journey_user_module_sequencing as jums
            using t$tblinputmoduleids, public.journey_modules
                where t$tblinputmoduleids.module_id = journey_modules.module_id and jums.journey_id = journey_modules.module_id;
            /* 27. */
            insert into public.journey_modules_archive (journey_module_key, journey_id, module_id, updated_on, order_no, added_on, archived_on)
            select
                journey_module_key, journey_id, journey_modules.module_id, updated_on, order_no, added_on, var_now
                from public.journey_modules
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = journey_modules.module_id;
            delete from public.journey_modules as jm
            using t$tblinputmoduleids
                where t$tblinputmoduleids.module_id = jm.module_id;
            /* 28. */
            insert into public.journey_mandatory_learning_archive (journey_id, learning_item_type, learning_item_id, meta_data, updated_on, skill_id, order_no, launch_day, archived_on)
            select
                journey_mandatory_learning.journey_id, learning_item_type, learning_item_id, meta_data, journey_mandatory_learning.updated_on, skill_id, journey_mandatory_learning.order_no, launch_day, var_now
                from public.journey_mandatory_learning
                inner join public.journey_modules
                    on journey_mandatory_learning.journey_id = journey_modules.journey_id
                inner join t$tblinputmoduleids
                    on t$tblinputmoduleids.module_id = journey_modules.module_id;
            delete from public.journey_mandatory_learning
            using t$tblinputmoduleids, public.journey_modules
                where t$tblinputmoduleids.module_id = journey_modules.module_id and journey_mandatory_learning.journey_id = journey_modules.journey_id;
            /* 29. */
            insert into public.question_collection_archive (question_id, question_definition, question_context_type, question_context_id, updated_on, archived_on)
            select
                question_id, question_definition, question_context_type, question_context_id, updated_on, var_now
                from public.question_collection
                inner join t$tblmoduleactivities
                    on t$tblmoduleactivities.activity_id = question_collection.question_context_id and question_collection.question_context_type in (1, 3, 2);
            /* 30. */
            insert into public.assignment_rubrics_archive (rubric_id, question_id, rubric_definition, created_by, updated_on, target_score, weightage, archived_on)
            select
                rubric_id, assignment_rubrics.question_id, rubric_definition, created_by, assignment_rubrics.updated_on, target_score, weightage, var_now
                from public.assignment_rubrics
                inner join public.question_collection
                    on assignment_rubrics.question_id = question_collection.question_id and question_collection.question_context_type = 2
                inner join t$tblmoduleactivities
                    on question_collection.question_context_id = t$tblmoduleactivities.activity_id;
            delete from public.question_collection as qc
            using t$tblmoduleactivities
                where t$tblmoduleactivities.activity_id = qc.question_context_id and qc.question_context_type in (1, 3, 2);
            /* 31. */
            insert into public.file_attachment_pages_archive (attachment_id, page_sequence, page_url, page_size, updated_on, archived_on)
            select
                file_attachment_pages.attachment_id, page_sequence, page_url, page_size, file_attachment_pages.updated_on, var_now
                from public.file_attachment_pages
                inner join public.file_attachments
                    on file_attachments.attachment_id = file_attachment_pages.attachment_id and file_attachments.attachment_context_type = 3
                inner join
                /* 3 - assignment question */
                public.question_collection
                    on question_collection.question_id = file_attachments.attachment_context_id and question_collection.question_context_type = 2
                inner join
                /* question_context_type 2 is for assignment */
                t$tblmoduleactivities
                    on question_collection.question_context_id = t$tblmoduleactivities.activity_id and t$tblmoduleactivities.activity_type_id = 2;
            /* activity type id 2 is for assignment */
            delete from public.file_attachment_pages
            using t$tblmoduleactivities, public.question_collection, public.file_attachments
                where question_collection.question_context_id = t$tblmoduleactivities.activity_id and t$tblmoduleactivities.activity_type_id = 2 and (question_collection.question_id = file_attachments.attachment_context_id and question_collection.question_context_type = 2) and (file_attachments.attachment_id = file_attachment_pages.attachment_id and file_attachments.attachment_context_type = 3);
            /* activity type id 2 is for assignment */
            /* 32. */
            insert into public.file_attachment_pages_archive (attachment_id, page_sequence, page_url, page_size, updated_on, archived_on)
            select
                file_attachment_pages.attachment_id, page_sequence, page_url, page_size, file_attachment_pages.updated_on, var_now
                from public.file_attachment_pages
                inner join public.file_attachments
                    on file_attachments.attachment_id = file_attachment_pages.attachment_id and file_attachments.attachment_context_type = 6
                inner join
                /* 6 - assignment */
                t$tblmoduleactivities
                    on file_attachments.attachment_context_id = t$tblmoduleactivities.activity_id and t$tblmoduleactivities.activity_type_id = 2;
            /* activity type id 2 is for assignment */
            delete from public.file_attachment_pages
            using t$tblmoduleactivities, public.file_attachments
                where file_attachments.attachment_context_id = t$tblmoduleactivities.activity_id and t$tblmoduleactivities.activity_type_id = 2 and (file_attachments.attachment_id = file_attachment_pages.attachment_id and file_attachments.attachment_context_type = 6);
            /* activity type id 2 is for assignment */
            /* 33. */
            insert into public.file_attachment_pages_archive (attachment_id, page_sequence, page_url, page_size, updated_on, archived_on)
            select
                file_attachment_pages.attachment_id, page_sequence, page_url, page_size, file_attachment_pages.updated_on, var_now
                from public.file_attachment_pages
                inner join public.file_attachments
                    on file_attachments.attachment_id = file_attachment_pages.attachment_id and file_attachments.attachment_context_type = 1
                inner join
                /* activity */
                t$tblmoduleactivities
                    on file_attachments.attachment_context_id = t$tblmoduleactivities.activity_id;
            delete from public.file_attachment_pages
            using t$tblmoduleactivities, public.file_attachments
                where file_attachments.attachment_context_id = t$tblmoduleactivities.activity_id and (file_attachments.attachment_id = file_attachment_pages.attachment_id and file_attachments.attachment_context_type = 1);
            /* 34. */
            insert into public.file_attachment_pages_archive (attachment_id, page_sequence, page_url, page_size, updated_on, archived_on)
            select
                file_attachment_pages.attachment_id, page_sequence, page_url, page_size, file_attachment_pages.updated_on, var_now
                from public.file_attachment_pages
                inner join public.file_attachments
                    on file_attachments.attachment_id = file_attachment_pages.attachment_id and file_attachments.attachment_context_type = 8
                inner join
                /* module */
                t$tblinputmoduleids
                    on file_attachments.attachment_context_id = t$tblinputmoduleids.module_id;
            delete from public.file_attachment_pages
            using t$tblinputmoduleids, public.file_attachments
                where file_attachments.attachment_context_id = t$tblinputmoduleids.module_id and (file_attachments.attachment_id = file_attachment_pages.attachment_id and file_attachments.attachment_context_type = 8);
            /* 35. */
            insert into public.document_activity_pages_archive (activity_id, page_sequence, page_url, page_preview_url, page_size, preview_size, updated_on, archived_on)
            select
                document_activity_pages.activity_id, page_sequence, page_url, page_preview_url, page_size, preview_size, document_activity_pages.updated_on, var_now
                from public.document_activity_pages
                inner join t$tblmoduleactivities
                    on document_activity_pages.activity_id = t$tblmoduleactivities.activity_id;
            delete from public.document_activity_pages
            using t$tblmoduleactivities
                where document_activity_pages.activity_id = t$tblmoduleactivities.activity_id;
            /* 36. */
            insert into public.document_activity_details_archive (activity_id, original_file_url, file_extn, created_by, updated_on, is_downloadable, archived_on)
            select
                document_activity_details.activity_id, original_file_url, file_extn, created_by, updated_on, is_downloadable, var_now
                from public.document_activity_details
                inner join t$tblmoduleactivities
                    on document_activity_details.activity_id = t$tblmoduleactivities.activity_id;
            delete from public.document_activity_details
            using t$tblmoduleactivities
                where document_activity_details.activity_id = t$tblmoduleactivities.activity_id;
            /* 37. */
            insert into public.flashcard_page_items_archive (flashcard_activity_id, flashcard_page_id, flashcard_page_item_id, item_sequence, item_content, updated_on, item_type, item_media_resource, archived_on)
            select
                flashcard_activity_id, flashcard_page_id, flashcard_page_item_id, item_sequence, item_content, updated_on, item_type, item_media_resource, var_now
                from public.flashcard_page_items
                inner join t$tblmoduleactivities
                    on flashcard_page_items.flashcard_activity_id = t$tblmoduleactivities.activity_id;
            delete from public.flashcard_page_items
            using t$tblmoduleactivities
                where flashcard_page_items.flashcard_activity_id = t$tblmoduleactivities.activity_id;
            /* 38. */
            insert into public.flashcard_activity_pages_archive (flashcard_activity_id, flashcard_page_id, page_sequence, page_metadata, updated_on, archived_on)
            select
                flashcard_activity_id, flashcard_page_id, page_sequence, page_metadata, updated_on, var_now
                from public.flashcard_activity_pages
                inner join t$tblmoduleactivities
                    on flashcard_activity_pages.flashcard_activity_id = t$tblmoduleactivities.activity_id;
            delete from public.activity_view_log
            using public.flashcard_activity_pages, t$tblmoduleactivities
                where flashcard_activity_pages.flashcard_activity_id = t$tblmoduleactivities.activity_id;
            /* 39. */
            insert into public.activity_view_log_archive (activity_id, user_id, allowed_view_count, updated_on, archived_on)
            select
                activity_view_log.activity_id, user_id, allowed_view_count, updated_on, var_now
                from public.activity_view_log
                inner join t$tblmoduleactivities
                    on activity_view_log.activity_id = t$tblmoduleactivities.activity_id;
            delete from public.activity_view_log
            using t$tblmoduleactivities
                where activity_view_log.activity_id = t$tblmoduleactivities.activity_id;
            /* 40. */
            insert into public.assignments_archive (assignment_id, created_by, grading_settings, response_settings, assignment_due_date, updated_on, assignment_status, archived_on)
            select
                assignment_id, created_by, grading_settings, response_settings, assignment_due_date, updated_on, assignment_status, var_now
                from public.assignments
                inner join t$tblmoduleactivities
                    on assignments.assignment_id = t$tblmoduleactivities.activity_id;
            delete from public.assignments
            using t$tblmoduleactivities
                where assignments.assignment_id = t$tblmoduleactivities.activity_id;
            /* 41. */
            insert into public.quiz_question_objects_archive (quiz_id, question_no, question_type, difficulty_level, question_ser_string, updated_on, section_name, answer_explanation, archived_on, section_id)
            select
                quiz_id, question_no, question_type, difficulty_level, question_ser_string, updated_on, section_name, answer_explanation, var_now, section_id
                from public.quiz_question_objects
                inner join t$tblmoduleactivities
                    on quiz_question_objects.quiz_id = t$tblmoduleactivities.activity_id;
            delete from public.quiz_question_objects
            using t$tblmoduleactivities
                where quiz_question_objects.quiz_id = t$tblmoduleactivities.activity_id;
            /* 42. */
            insert into public.quizzes_archive (quiz_id, quiz_status, quiz_type, quiz_time_limit, quiz_author, quiz_created_on, quiz_launched_on, is_revealed, is_published, questions_count, quiz_metadata, updated_on, archived_on)
            select
                quiz_id, quiz_status, quiz_type, quiz_time_limit, quiz_author, quiz_created_on, quiz_launched_on, is_revealed, is_published, questions_count, quiz_metadata, updated_on, var_now
                from public.quizzes
                inner join t$tblmoduleactivities
                    on quizzes.quiz_id = t$tblmoduleactivities.activity_id;
            delete from public.quizzes
            using t$tblmoduleactivities
                where quizzes.quiz_id = t$tblmoduleactivities.activity_id;
            /* 43. */
            insert into public.module_activities_mapping_archive (module_id, activity_id, activity_order, updated_on, mapping_type, mapping_meta_data, archived_on)
            select
                module_activities_mapping.module_id, activity_id, activity_order, updated_on, mapping_type, mapping_meta_data, var_now
                from public.module_activities_mapping
                inner join t$tblinputmoduleids
                    on module_activities_mapping.module_id = t$tblinputmoduleids.module_id;
            delete from public.module_activities_mapping
            using t$tblinputmoduleids
                where module_activities_mapping.module_id = t$tblinputmoduleids.module_id;
            /* 44. */
            insert into public.activity_view_log_archive (activity_id, user_id, allowed_view_count, updated_on, archived_on)
            select
                activity_view_log.activity_id, user_id, allowed_view_count, updated_on, var_now
                from public.activity_view_log
                inner join t$tblmoduleactivities
                    on activity_view_log.activity_id = t$tblmoduleactivities.activity_id;
            delete from public.activity_view_log
            using t$tblmoduleactivities
                where activity_view_log.activity_id = t$tblmoduleactivities.activity_id;
            /* 45. */
            insert into public.activities_archive (activity_type_id, activity_id, activity_name, activity_meta_information, activity_volume, updated_on, is_mandatory, is_valid, estimated_duration, is_downloadable, archived_on)
            select
                activities.activity_type_id, activities.activity_id, activity_name, activity_meta_information, activity_volume, updated_on, is_mandatory, is_valid, estimated_duration, is_downloadable, var_now
                from public.activities
                inner join t$tblmoduleactivities
                    on activities.activity_id = t$tblmoduleactivities.activity_id;
            delete from public.activities
            using t$tblmoduleactivities
                where activities.activity_id = t$tblmoduleactivities.activity_id;
            /* 46. */
            insert into public.modules_archive (skill_id, topic_id, module_id, module_type, module_est_time, module_activity_count, module_author, module_name, module_description, module_lessonid, module_state, module_metadata, module_publish_date, module_completion_days, module_auto_publish, updated_on, module_due_date, module_image_url, allow_self_enrollment, target_competency_level, average_rating, search_keywords, search_priority, module_order, provider_meeting_id, all_skill_ids, archived_on, archived_by)
            select
                skill_id, topic_id, modules.module_id, module_type, module_est_time, module_activity_count, module_author, module_name, module_description, module_lessonid, module_state, module_metadata, module_publish_date, module_completion_days, module_auto_publish, updated_on, module_due_date, module_image_url, allow_self_enrollment, target_competency_level, average_rating, search_keywords, search_priority, module_order, provider_meeting_id, all_skill_ids, var_now, par_adminuserid
                from public.modules
                inner join t$tblinputmoduleids
                    on modules.module_id = t$tblinputmoduleids.module_id;
            delete from public.modules
            using t$tblinputmoduleids
                where modules.module_id = t$tblinputmoduleids.module_id;
            /* leaderboard log -- */
            insert into public.leaderboard_log_archive (user_id, event_identifier, event_date, event_entity_id, points_earned, points_metadata, updated_on, skill_id, archived_on)
            select
                leaderboard_log.user_id, event_identifier, event_date, event_entity_id, points_earned, points_metadata, updated_on, skill_id, var_now
                from public.leaderboard_log
                join t$tblmoduleaudiences
                    on leaderboard_log.user_id = t$tblmoduleaudiences.user_id and leaderboard_log.event_entity_id = t$tblmoduleaudiences.module_id
                where lower(leaderboard_log.event_identifier) in (lower('onselfpacedmodulecompleted'), lower('onearlyselfpacedmodulecompletion'), lower('onclassroommodulecompletion'), lower('externalclassroommodulecompletion'), lower('onclassroomsurveysubmitted'), lower('onselfpacedmodulesurveysubmitted'))
            union all
            select
                leaderboard_log.user_id, event_identifier, event_date, event_entity_id, points_earned, points_metadata, updated_on, skill_id, var_now
                from public.leaderboard_log
                join t$tblmoduleaudiences
                    on leaderboard_log.user_id = t$tblmoduleaudiences.user_id
                inner join t$tblmoduleactivities
                    on leaderboard_log.event_entity_id = t$tblmoduleaudiences.module_id
                where lower(leaderboard_log.event_identifier) in (lower('ondocumentactivitycompleted'), lower('onassignmentactivitycompleted'), lower('onquizactivitypasscompleted'), lower('onquizactivityfailcompleted'), lower('onweblinkactivitycompleted'), lower('onvideoactivitycompleted'), lower('oninteractiveactivitycompleted'), lower('onyoutubeactivitycompleted'), lower('onflashcardactivitycompleted'), lower('onselfpacedmoduleactivitycompleted'));
            insert into t$tblleaderboardpoints
            select
                leaderboard_log.user_id, points_earned
                from public.leaderboard_log
                join t$tblmoduleaudiences
                    on leaderboard_log.user_id = t$tblmoduleaudiences.user_id and leaderboard_log.event_entity_id = t$tblmoduleaudiences.module_id
                where lower(leaderboard_log.event_identifier) in (lower('onselfpacedmodulecompleted'), lower('onearlyselfpacedmodulecompletion'), lower('onclassroommodulecompletion'), lower('externalclassroommodulecompletion'), lower('onclassroomsurveysubmitted'), lower('onselfpacedmodulesurveysubmitted'))
            union all
            select
                leaderboard_log.user_id, points_earned
                from public.leaderboard_log
                join t$tblmoduleaudiences
                    on leaderboard_log.user_id = t$tblmoduleaudiences.user_id
                inner join t$tblmoduleactivities
                    on leaderboard_log.event_entity_id = t$tblmoduleaudiences.module_id
                where lower(leaderboard_log.event_identifier) in (lower('ondocumentactivitycompleted'), lower('onassignmentactivitycompleted'), lower('onquizactivitypasscompleted'), lower('onquizactivityfailcompleted'), lower('onweblinkactivitycompleted'), lower('onvideoactivitycompleted'), lower('oninteractiveactivitycompleted'), lower('onyoutubeactivitycompleted'), lower('onflashcardactivitycompleted'), lower('onselfpacedmoduleactivitycompleted'));
            delete from public.leaderboard_log
            using t$tblmoduleaudiences
                where lower(leaderboard_log.event_identifier) in (lower('onselfpacedmodulecompleted'), lower('onearlyselfpacedmodulecompletion'), lower('onclassroommodulecompletion'), lower('externalclassroommodulecompletion'), lower('onclassroomsurveysubmitted'), lower('onselfpacedmodulesurveysubmitted')) and (leaderboard_log.user_id = t$tblmoduleaudiences.user_id and leaderboard_log.event_entity_id = t$tblmoduleaudiences.module_id);
            delete from public.leaderboard_log
            using t$tblmoduleactivities, t$tblmoduleaudiences
                where lower(leaderboard_log.event_identifier) in (lower('ondocumentactivitycompleted'), lower('onassignmentactivitycompleted'), lower('onquizactivitypasscompleted'), lower('onquizactivityfailcompleted'), lower('onweblinkactivitycompleted'), lower('onvideoactivitycompleted'), lower('oninteractiveactivitycompleted'), lower('onyoutubeactivitycompleted'), lower('onflashcardactivitycompleted'), lower('onselfpacedmoduleactivitycompleted')) and (leaderboard_log.event_entity_id = t$tblmoduleactivities.activity_id and leaderboard_log.user_id = t$tblmoduleaudiences.user_id);
            update public.leaderboard_log as ll
            set points_earned = (select
                sum(points)
                from t$tblleaderboardpoints
                where user_id = ll.user_id), updated_on = timezone('utc', current_timestamp(6))
            from t$tblleaderboardpoints
                where lower(event_identifier) = lower('archivedmodule') and ll.user_id = t$tblleaderboardpoints.user_id;
            insert into public.leaderboard_log (user_id, event_identifier, event_date, event_entity_id, points_earned, points_metadata, updated_on, skill_id)
            select
                t$tblleaderboardpoints.user_id, 'archivedmodule', timezone('utc', current_timestamp(6)), 1, sum(points), '', timezone('utc', current_timestamp(6)), null
                from t$tblleaderboardpoints
                left outer join public.leaderboard_log
                    on lower(event_identifier) = lower('archivedmodule') and leaderboard_log.user_id = t$tblleaderboardpoints.user_id
                where leaderboard_log.user_id is null
                group by t$tblleaderboardpoints.user_id;
            /* - journey summary update --- */
            create temporary table t$tmpjourneysummary
            (journey_id integer,
                user_id integer,
                learning_items_assigned integer,
                learning_items_completed integer,
                learning_items_count integer,
                is_complete integer);
            insert into t$tmpjourneysummary
            select
                journey_id, user_id, (select
                    count(1)
                    from t$tmpjourneymodule
                    where journeyid = t$journeydetails.journey_id and user_id = t$journeydetails.user_id), (select
                    coalesce(sum(case
                        when iscomplete = 1 then 1
                        else 0
                    end), 0)
                    from t$tmpjourneymodule
                    where journeyid = t$journeydetails.journey_id and user_id = t$journeydetails.user_id), (select
                    modulecount
                    from t$tbljourneymodulecounts
                    where t$tbljourneymodulecounts.journeyid = t$journeydetails.journey_id
                    limit 1), (select
                    case
                        when (sum(case
                            when iscomplete = 1 then 1
                            else 0
                        end) = (select
                            modulecount
                            from t$tbljourneymodulecounts
                            where t$tbljourneymodulecounts.journeyid = t$journeydetails.journey_id and user_id = t$journeydetails.user_id
                            limit 1)) then 1
                        else 0
                    end
                    from t$tmpjourneymodule)
                from t$journeydetails;
            update public.journey_user_summary
            set is_complete = t$tmpjourneysummary.is_complete, learning_items_assigned = coalesce(t$tmpjourneysummary.learning_items_assigned, 0), learning_items_completed = coalesce(t$tmpjourneysummary.learning_items_completed, 0), learning_items_count = coalesce(t$tmpjourneysummary.learning_items_count, 0)
            from t$tmpjourneysummary
                where journey_user_summary.journey_id = t$tmpjourneysummary.journey_id and journey_user_summary.user_id = t$tmpjourneysummary.user_id;
            insert into public.journey_user_summary (journey_id, user_id, learning_items_assigned, learning_items_completed, learning_items_count, is_complete)
            select
                t$tmpjourneysummary.journey_id, t$tmpjourneysummary.user_id, coalesce(t$tmpjourneysummary.learning_items_assigned, 0), coalesce(t$tmpjourneysummary.learning_items_completed, 0), coalesce(t$tmpjourneysummary.learning_items_count, 0), t$tmpjourneysummary.is_complete
                from t$tmpjourneysummary
                left outer join public.journey_user_summary
                    on t$tmpjourneysummary.journey_id = journey_user_summary.journey_id and t$tmpjourneysummary.user_id = journey_user_summary.user_id
                where journey_user_summary.user_id is null;
            /* -- */
            
            /*
            [7811 - severity critical - postgresql doesn't support the @@trancount function. review the converted code to make sure that the user-defined function produces the same results as the source code.]
            if @@trancount > 0
                     commit
            */
            exception
                when others then
                    error_catch$error_number := '0';
                    error_catch$error_severity := '0';
                    error_catch$error_line := '0';
                    error_catch$error_procedure := 'archivemodules';
                    get stacked diagnostics error_catch$error_state = returned_sqlstate,
                        error_catch$error_message = message_text;
                    /*
                    [7811 - severity critical - postgresql doesn't support the @@trancount function. review the converted code to make sure that the user-defined function produces the same results as the source code.]
                    if @@trancount > 0
                             rollback
                    */
                    select
                        error_catch$error_message
                        into var_error;
        end;
    end if;
    /*
    
    drop table if exists t$tblinputmoduleids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblmoduleaudiences;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblleaderboardpoints;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblmoduleactivities;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$assignmentidstoremovenotifications;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$journeydetails;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tbljourneymodulecounts;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tmpjourneymodule;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tmpjourneysummary;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;