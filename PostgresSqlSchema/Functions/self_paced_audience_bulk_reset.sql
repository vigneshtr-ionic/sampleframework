CREATE OR REPLACE FUNCTION public.self_paced_audience_bulk_reset(par_useridsjson text, par_moduleid integer, par_isautoreset numeric DEFAULT 0, par_isunenrollment numeric DEFAULT 0, par_resettype integer DEFAULT 1, par_candeletecertificate numeric DEFAULT 1, INOUT p_refcur refcursor DEFAULT NULL::refcursor, INOUT p_refcur_2 refcursor DEFAULT NULL::refcursor, INOUT p_refcur_3 refcursor DEFAULT NULL::refcursor, INOUT p_refcur_4 refcursor DEFAULT NULL::refcursor)
 RETURNS record
 LANGUAGE plpgsql
AS $function$
/* Add the parameters for the stored procedure here */
DECLARE
    var_now TIMESTAMP WITHOUT TIME ZONE DEFAULT CURRENT_TIMESTAMP(6) ;
    var_error TEXT DEFAULT NULL;
    var_resetDelayInDays INTEGER;
    var_moduleType INTEGER;
    
BEGIN

 DROP TABLE IF EXISTS t$tblinputuserids;
    
    
    DROP TABLE IF EXISTS t$tblmoduleactivities;
   
    
    DROP TABLE IF EXISTS t$blobassetstodelete;
    
    
    DROP TABLE IF EXISTS t$assignmentidstoremovenotifications;
   
    DROP TABLE IF EXISTS t$surveyresponsetokens;
   
   SELECT (Module_Metadata->>'resetDelayInDays')::int into var_resetDelayInDays  FROM Modules WHERE Module_Id = par_moduleid;
    
    var_moduleType := (SELECT
        module_type
        FROM public.modules
        WHERE module_id = par_moduleId);
    CREATE TEMPORARY TABLE t$tblinputuserids
    (user_id INTEGER);
    CREATE TEMPORARY TABLE t$tblmoduleactivities
    (activity_id INTEGER,
        activity_type_id INTEGER);
    CREATE TEMPORARY TABLE t$blobassetstodelete
    (blob_url VARCHAR(1000));
    CREATE TEMPORARY TABLE t$assignmentidstoremovenotifications
    (assignment_id INTEGER);
    CREATE TEMPORARY TABLE t$surveyresponsetokens
    (token VARCHAR(500));

    IF EXISTS (SELECT
        1
        FROM public.modules
        WHERE module_id = par_moduleId) THEN
        BEGIN
           
           raise notice 'par_useridsjson %',par_useridsjson;
            INSERT INTO t$tblinputuserids
            			SELECT DISTINCT value::int
            			FROM json_array_elements_text(par_useridsjson::json)
            			INNER JOIN Module_Audiences
            				on Module_Audiences.User_Id = value::int
            			WHERE Module_Audiences.Module_ID = par_moduleid;
            /* Activities of the module */
            INSERT INTO t$tblmoduleactivities (activity_id, activity_type_id)
            SELECT DISTINCT
                activities.activity_id, activities.activity_type_id
                FROM public.activities
                INNER JOIN public.module_activities_mapping
                    ON activities.activity_id = module_activities_mapping.activity_id
                WHERE module_id = par_moduleId;
            INSERT INTO t$assignmentidstoremovenotifications (assignment_id)
            SELECT DISTINCT
                t$tblmoduleactivities.activity_id
                FROM t$tblmoduleactivities
                WHERE t$tblmoduleactivities.activity_type_id = 2;
            /* Activity Type Id 2 is for ASSIGNMENT */
            /* Archive Module_Audiences record */

            IF par_isAutoReset = 1 OR par_resetType = 3 THEN
                INSERT INTO public.module_audiences_archive (module_id, user_id, completion_due_date, published_on, is_complete, completed_on, updated_on, is_replay_accessible, participant_duration, participation_log, audience_metadata, completion_percentage, cumulative_time_spent, enrollment_type, archived_on, started_on, last_accessed_on, average_score, archival_type)
                SELECT
                    module_id, module_audiences.user_id, completion_due_date, published_on, is_complete, completed_on, updated_on, is_replay_accessible, participant_duration, participation_log, audience_metadata, completion_percentage, cumulative_time_spent, enrollment_type, var_now, started_on, last_accessed_on, average_score, par_resetType
                    FROM public.module_audiences
                    INNER JOIN t$tblinputuserids
                        ON t$tblinputuserids.user_id = module_audiences.user_id
                    WHERE module_audiences.module_id = par_moduleId;
            END IF;
            /* removing module usage entries for users */
            /* tables to remove records */
            /* 1. Participant_Activity_Engagement_Analytics */
            INSERT INTO public.participant_activity_engagement_analytics_deleted (participant_id, participant_session_id, activity_id, activity_engagement_metadata, activity_current_engagement_metadata, updated_on)
            SELECT
                participant_id, participant_session_id, participant_activity_engagement_analytics.activity_id, activity_engagement_metadata, activity_current_engagement_metadata, var_now
                FROM public.participant_activity_engagement_analytics
                INNER JOIN t$tblmoduleactivities
                    ON participant_activity_engagement_analytics.activity_id = t$tblmoduleactivities.activity_id
                INNER JOIN t$tblinputuserids
                    ON participant_activity_engagement_analytics.participant_id = t$tblinputuserids.user_id;
            DELETE FROM public.participant_activity_engagement_analytics
            USING t$tblinputuserids, t$tblmoduleactivities
                WHERE participant_activity_engagement_analytics.participant_id = t$tblinputuserids.user_id AND participant_activity_engagement_analytics.activity_id = t$tblmoduleactivities.activity_id;
            /* 2. Learner_Activity_Completion */
            INSERT INTO public.learner_activity_completion_deleted (activity_id, user_id, completion_metadata, is_complete, completed_on, cumulative_time_spent, updated_on)
            SELECT
                learner_activity_completion.activity_id, learner_activity_completion.user_id, completion_metadata, is_complete, completed_on, cumulative_time_spent, var_now
                FROM public.learner_activity_completion
                INNER JOIN t$tblmoduleactivities
                    ON learner_activity_completion.activity_id = t$tblmoduleactivities.activity_id
                INNER JOIN t$tblinputuserids
                    ON learner_activity_completion.user_id = t$tblinputuserids.user_id;
            DELETE FROM public.learner_activity_completion
            USING t$tblinputuserids, t$tblmoduleactivities
                WHERE learner_activity_completion.user_id = t$tblinputuserids.user_id AND learner_activity_completion.activity_id = t$tblmoduleactivities.activity_id;
            /* 3. Learner_Activity_Analytics */
            INSERT INTO public.learner_activity_analytics_deleted (analytics_id, user_id, activity_id, start_time, end_time, meta_data, updated_on)
            SELECT
                analytics_id, learner_activity_analytics.user_id, learner_activity_analytics.activity_id, start_time, end_time, meta_data, var_now
                FROM public.learner_activity_analytics
                INNER JOIN t$tblmoduleactivities
                    ON learner_activity_analytics.activity_id = t$tblmoduleactivities.activity_id
                INNER JOIN t$tblinputuserids
                    ON learner_activity_analytics.user_id = t$tblinputuserids.user_id;
            DELETE FROM public.learner_activity_analytics
            USING t$tblinputuserids, t$tblmoduleactivities
                WHERE learner_activity_analytics.user_id = t$tblinputuserids.user_id AND learner_activity_analytics.activity_id = t$tblmoduleactivities.activity_id;
            /* 4. Learner_Module_Summary */
            INSERT INTO public.learner_module_summary_deleted (module_id, user_id, completed_activities, updated_on)
            SELECT
                module_id, learner_module_summary.user_id, completed_activities, var_now
                FROM public.learner_module_summary
                INNER JOIN t$tblinputuserids
                    ON learner_module_summary.user_id = t$tblinputuserids.user_id
                WHERE learner_module_summary.module_id = par_moduleId;
            DELETE FROM public.learner_module_summary
            USING t$tblinputuserids
                WHERE learner_module_summary.module_id = par_moduleId AND learner_module_summary.user_id = t$tblinputuserids.user_id;
            /* 5. Quiz_Participants */
            INSERT INTO public.quiz_participants_deleted (quiz_id, participant_user_id, participant_status, updated_on, timespent, meta_data)
            SELECT
                quiz_id, participant_user_id, participant_status, var_now, timespent, meta_data
                FROM public.quiz_participants
                INNER JOIN t$tblmoduleactivities
                    ON quiz_participants.quiz_id = t$tblmoduleactivities.activity_id
                INNER JOIN t$tblinputuserids
                    ON quiz_participants.participant_user_id = t$tblinputuserids.user_id
                WHERE t$tblmoduleactivities.activity_type_id = 3;
            /* Activity Type Id 3 is for QUIZ */
            DELETE FROM public.quiz_participants
            USING t$tblinputuserids, t$tblmoduleactivities
                WHERE t$tblmoduleactivities.activity_type_id = 3 AND (quiz_participants.participant_user_id = t$tblinputuserids.user_id AND quiz_participants.quiz_id = t$tblmoduleactivities.activity_id);
            /* Activity Type Id 3 is for QUIZ */
            /* 6 Quiz_Participant_Answers */
            INSERT INTO public.quiz_participant_answers_deleted (quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, updated_on, participant_answer_data)
            SELECT
                quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, var_now, participant_answer_data
                FROM public.quiz_participant_answers
                INNER JOIN t$tblmoduleactivities
                    ON quiz_participant_answers.quiz_id = t$tblmoduleactivities.activity_id
                INNER JOIN t$tblinputuserids
                    ON quiz_participant_answers.participant_user_id = t$tblinputuserids.user_id
                WHERE t$tblmoduleactivities.activity_type_id = 3;
            /* Activity Type Id 3 is for QUIZ */
            DELETE FROM public.quiz_participant_answers
            USING t$tblinputuserids, t$tblmoduleactivities
                WHERE t$tblmoduleactivities.activity_type_id = 3 AND (quiz_participant_answers.participant_user_id = t$tblinputuserids.user_id AND quiz_participant_answers.quiz_id = t$tblmoduleactivities.activity_id);
            /* Activity Type Id 3 is for QUIZ */
            /* 7. Quiz_Participants_Past_Attempts */
            INSERT INTO public.quiz_participants_past_attempts_deleted (quiz_id, participant_user_id, participant_status, updated_on, timespent, attempt_number)
            SELECT
                quiz_id, participant_user_id, participant_status, var_now, timespent, attempt_number
                FROM public.quiz_participants_past_attempts
                INNER JOIN t$tblmoduleactivities
                    ON quiz_participants_past_attempts.quiz_id = t$tblmoduleactivities.activity_id
                INNER JOIN t$tblinputuserids
                    ON quiz_participants_past_attempts.participant_user_id = t$tblinputuserids.user_id
                WHERE t$tblmoduleactivities.activity_type_id = 3;
            /* Activity Type Id 3 is for QUIZ */
            DELETE FROM public.quiz_participants_past_attempts
            USING t$tblinputuserids, t$tblmoduleactivities
                WHERE t$tblmoduleactivities.activity_type_id = 3 AND (quiz_participants_past_attempts.participant_user_id = t$tblinputuserids.user_id AND quiz_participants_past_attempts.quiz_id = t$tblmoduleactivities.activity_id);
            /* Activity Type Id 3 is for QUIZ */
            /* 8. Quiz_Participant_Answers_Past_Attempts */
            INSERT INTO public.quiz_participant_answers_past_attempts_deleted (quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, updated_on, attempt_number, participant_answer_data)
            SELECT
                quiz_id, question_no, participant_user_id, participant_answer, is_correct, participant_workings, var_now, attempt_number, participant_answer_data
                FROM public.quiz_participant_answers_past_attempts
                INNER JOIN t$tblmoduleactivities
                    ON quiz_participant_answers_past_attempts.quiz_id = t$tblmoduleactivities.activity_id
                INNER JOIN t$tblinputuserids
                    ON quiz_participant_answers_past_attempts.participant_user_id = t$tblinputuserids.user_id
                WHERE t$tblmoduleactivities.activity_type_id = 3;
            /* Activity Type Id 3 is for QUIZ */
            DELETE FROM public.quiz_participant_answers_past_attempts
            USING t$tblinputuserids, t$tblmoduleactivities
                WHERE t$tblmoduleactivities.activity_type_id = 3 AND (quiz_participant_answers_past_attempts.participant_user_id = t$tblinputuserids.user_id AND quiz_participant_answers_past_attempts.quiz_id = t$tblmoduleactivities.activity_id);
            /* Activity Type Id 3 is for QUIZ */
            /* 9. Question_User_Responses --FLAHSCARD */
            INSERT INTO public.question_user_responses_deleted (question_id, user_id, user_response, user_response_metadata, updated_on)
            SELECT
                question_user_responses.question_id, question_user_responses.user_id, user_response, user_response_metadata, var_now
                FROM public.question_user_responses
                INNER JOIN t$tblinputuserids
                    ON question_user_responses.user_id = t$tblinputuserids.user_id
                INNER JOIN public.question_collection
                    ON question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 3
                INNER JOIN
                /* Question_Context_Type 3 is for FLASHCARD */
                t$tblmoduleactivities
                    ON question_collection.question_context_id = t$tblmoduleactivities.activity_id
                WHERE t$tblmoduleactivities.activity_type_id = 12;
            /* Activity Type Id 12 is for FLASHCARD */
            DELETE FROM public.question_user_responses
            USING t$tblmoduleactivities, public.question_collection, t$tblinputuserids
                WHERE t$tblmoduleactivities.activity_type_id = 12 AND (question_collection.question_context_id = t$tblmoduleactivities.activity_id AND (question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 3) AND question_user_responses.user_id = t$tblinputuserids.user_id);
            /* Activity Type Id 12 is for FLASHCARD */
            /* 10. File_Attachment_Pages - ASSIGNMENT */
            INSERT INTO t$blobassetstodelete (blob_url)
            SELECT
                file_attachment_pages.page_url
                FROM public.file_attachment_pages
                INNER JOIN public.file_attachments
                    ON file_attachments.attachment_id = file_attachment_pages.attachment_id AND file_attachments.attachment_context_type IN (4, 15)
                INNER JOIN
                /* Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15 */
                public.question_user_responses
                    ON question_user_responses.question_id = file_attachments.attachment_context_id AND (question_user_responses.user_id = file_attachments.uploaded_by OR question_user_responses.user_id = file_attachments.uploaded_for)
                INNER JOIN public.question_collection
                    ON question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 2
                INNER JOIN
                /* Question_Context_Type 2 is for ASSIGNMENT */
                t$tblmoduleactivities
                    ON question_collection.question_context_id = t$tblmoduleactivities.activity_id AND t$tblmoduleactivities.activity_type_id = 2
                INNER JOIN
                /* Activity Type Id 2 is for ASSIGNMENT */
                t$tblinputuserids
                    ON t$tblinputuserids.user_id = question_user_responses.user_id;
            INSERT INTO public.file_attachment_pages_deleted (attachment_id, page_sequence, page_url, page_size, updated_on)
            SELECT
                file_attachment_pages.attachment_id, page_sequence, page_url, page_size, var_now
                FROM public.file_attachment_pages
                INNER JOIN public.file_attachments
                    ON file_attachments.attachment_id = file_attachment_pages.attachment_id AND file_attachments.attachment_context_type IN (4, 15)
                INNER JOIN
                /* Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15 */
                public.question_user_responses
                    ON question_user_responses.question_id = file_attachments.attachment_context_id AND (question_user_responses.user_id = file_attachments.uploaded_by OR question_user_responses.user_id = file_attachments.uploaded_for)
                INNER JOIN public.question_collection
                    ON question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 2
                INNER JOIN
                /* Question_Context_Type 2 is for ASSIGNMENT */
                t$tblmoduleactivities
                    ON question_collection.question_context_id = t$tblmoduleactivities.activity_id AND t$tblmoduleactivities.activity_type_id = 2
                INNER JOIN
                /* Activity Type Id 2 is for ASSIGNMENT */
                t$tblinputuserids
                    ON t$tblinputuserids.user_id = question_user_responses.user_id;
            DELETE FROM public.file_attachment_pages
            USING t$tblinputuserids, t$tblmoduleactivities, public.question_collection, public.question_user_responses, public.file_attachments
                WHERE t$tblinputuserids.user_id = question_user_responses.user_id AND (question_collection.question_context_id = t$tblmoduleactivities.activity_id AND t$tblmoduleactivities.activity_type_id = 2) AND (question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 2) AND (question_user_responses.question_id = file_attachments.attachment_context_id AND (question_user_responses.user_id = file_attachments.uploaded_by OR question_user_responses.user_id = file_attachments.uploaded_for)) AND (file_attachments.attachment_id = file_attachment_pages.attachment_id AND file_attachments.attachment_context_type IN (4, 15));
            /* 11. File_Attachments */
            INSERT INTO t$blobassetstodelete (blob_url)
            SELECT
                file_attachments.orginal_file_url
                FROM public.file_attachments
                INNER JOIN public.question_user_responses
                    ON question_user_responses.question_id = file_attachments.attachment_context_id AND (question_user_responses.user_id = file_attachments.uploaded_by OR question_user_responses.user_id = file_attachments.uploaded_for)
                INNER JOIN public.question_collection
                    ON question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 2
                INNER JOIN
                /* Question_Context_Type 2 is for ASSIGNMENT */
                t$tblmoduleactivities
                    ON question_collection.question_context_id = t$tblmoduleactivities.activity_id AND t$tblmoduleactivities.activity_type_id = 2
                INNER JOIN
                /* Activity Type Id 2 is for ASSIGNMENT */
                t$tblinputuserids
                    ON t$tblinputuserids.user_id = question_user_responses.user_id
                WHERE file_attachments.attachment_context_type IN (4, 15);
            /* Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15 */
            INSERT INTO public.file_attachments_deleted (attachment_context_type, attachment_context_id, attachment_id, orginal_file_url, file_extn, attachment_metadata, is_downloadable, updated_on, uploaded_by, uploaded_for)
            SELECT
                attachment_context_type, attachment_context_id, attachment_id, orginal_file_url, file_extn, attachment_metadata, is_downloadable, var_now, uploaded_by, uploaded_for
                FROM public.file_attachments
                INNER JOIN public.question_user_responses
                    ON question_user_responses.question_id = file_attachments.attachment_context_id AND (question_user_responses.user_id = file_attachments.uploaded_by OR question_user_responses.user_id = file_attachments.uploaded_for)
                INNER JOIN public.question_collection
                    ON question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 2
                INNER JOIN
                /* Question_Context_Type 2 is for ASSIGNMENT */
                t$tblmoduleactivities
                    ON question_collection.question_context_id = t$tblmoduleactivities.activity_id AND t$tblmoduleactivities.activity_type_id = 2
                INNER JOIN
                /* Activity Type Id 2 is for ASSIGNMENT */
                t$tblinputuserids
                    ON t$tblinputuserids.user_id = question_user_responses.user_id
                WHERE file_attachments.attachment_context_type IN (4, 15);
            /* Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15 */
            DELETE FROM public.file_attachments
            USING t$tblinputuserids, t$tblmoduleactivities, public.question_collection, public.question_user_responses
                WHERE file_attachments.attachment_context_type IN (4, 15) AND (t$tblinputuserids.user_id = question_user_responses.user_id AND (question_collection.question_context_id = t$tblmoduleactivities.activity_id AND t$tblmoduleactivities.activity_type_id = 2) AND (question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 2) AND (question_user_responses.question_id = file_attachments.attachment_context_id AND (question_user_responses.user_id = file_attachments.uploaded_by OR question_user_responses.user_id = file_attachments.uploaded_for)));
            /* Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15 */
            /* 12. Question_User_Responses - ASSIGNMENT */
            INSERT INTO public.question_user_responses_deleted (question_id, user_id, user_response, user_response_metadata, updated_on)
            SELECT
                question_user_responses.question_id, question_user_responses.user_id, user_response, user_response_metadata, var_now
                FROM public.question_user_responses
                INNER JOIN t$tblinputuserids
                    ON t$tblinputuserids.user_id = question_user_responses.user_id
                INNER JOIN public.question_collection
                    ON question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 2
                INNER JOIN
                /* Question_Context_Type 2 is for ASSIGNMENT */
                t$tblmoduleactivities
                    ON question_collection.question_context_id = t$tblmoduleactivities.activity_id AND t$tblmoduleactivities.activity_type_id = 2;
            /* Activity Type Id 2 is for ASSIGNMENT */
            DELETE FROM public.question_user_responses
            USING t$tblmoduleactivities, public.question_collection, t$tblinputuserids
                WHERE question_collection.question_context_id = t$tblmoduleactivities.activity_id AND t$tblmoduleactivities.activity_type_id = 2 AND (question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 2) AND t$tblinputuserids.user_id = question_user_responses.user_id;
            /* Activity Type Id 2 is for ASSIGNMENT */
            /* 13. Assignment_Participants */
            INSERT INTO public.assignment_participants_deleted (assignment_id, participant_user_id, participant_status, submitted_on, timespent, updated_on)
            SELECT
                assignment_id, participant_user_id, participant_status, submitted_on, timespent, updated_on
                FROM public.assignment_participants
                INNER JOIN t$tblinputuserids
                    ON t$tblinputuserids.user_id = assignment_participants.participant_user_id
                INNER JOIN t$tblmoduleactivities
                    ON t$tblmoduleactivities.activity_id = assignment_participants.assignment_id
                WHERE t$tblmoduleactivities.activity_type_id = 2;
            /* Activity Type Id 2 is for ASSIGNMENT */
            DELETE FROM public.assignment_participants
            USING t$tblmoduleactivities, t$tblinputuserids
                WHERE t$tblmoduleactivities.activity_type_id = 2 AND (t$tblmoduleactivities.activity_id = assignment_participants.assignment_id AND t$tblinputuserids.user_id = assignment_participants.participant_user_id);
            /* Activity Type Id 2 is for ASSIGNMENT */
            /* 14. Question_User_Responses - INTERACTIVE_VIDEO */
            INSERT INTO public.question_user_responses_deleted (question_id, user_id, user_response, user_response_metadata, updated_on)
            SELECT
                question_user_responses.question_id, question_user_responses.user_id, user_response, user_response_metadata, var_now
                FROM public.question_user_responses
                INNER JOIN public.question_collection
                    ON question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 1
                INNER JOIN
                /* Question Context Type 1 is for INTERACTIVE_VIDEO */
                t$tblinputuserids
                    ON t$tblinputuserids.user_id = question_user_responses.user_id
                INNER JOIN t$tblmoduleactivities
                    ON t$tblmoduleactivities.activity_id = question_collection.question_context_id
                WHERE t$tblmoduleactivities.activity_type_id = 8;
            /* Activity Type Id 8 is for VIDEO */
            DELETE FROM public.question_user_responses
            USING t$tblmoduleactivities, t$tblinputuserids, public.question_collection
                WHERE t$tblmoduleactivities.activity_type_id = 8 AND (t$tblmoduleactivities.activity_id = question_collection.question_context_id AND t$tblinputuserids.user_id = question_user_responses.user_id AND (question_collection.question_id = question_user_responses.question_id AND question_collection.question_context_type = 1));
            /* Activity Type Id 8 is for VIDEO */
            /* 15. User_Preference */
            INSERT INTO public.user_preference (user_id, user_preference, updated_on)
            SELECT
                t$tblinputuserids.user_id, CAST ('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' || CAST (COALESCE(module_audiences.cumulative_time_spent, 0) AS VARCHAR(100)) || ' }' AS TEXT)::jsonb, var_now
                FROM t$tblinputuserids
                INNER JOIN public.module_audiences
                    ON module_audiences.user_id = t$tblinputuserids.user_id AND module_audiences.module_id = par_moduleId
                LEFT OUTER JOIN public.user_preference
                    ON t$tblinputuserids.user_id = user_preference.user_id
                WHERE user_preference.User_Id IS NULL;
             raise notice 'User_Preference %','user preference update';
            UPDATE User_Preference
            				SET User_Preference = 
								case WHEN User_Preference.User_Preference is json then
									jsonb_set( User_Preference.User_Preference,'{}',
            					('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' || 
								COALESCE( Module_Audiences.Cumulative_Time_Spent, 0)::text || '}')::jsonb)
								ELSE
								jsonb_set(User_Preference.User_Preference, '{unEnrolledModulesCumulativeTimeSpent}',
								
								((User_Preference.User_Preference->>'unEnrolledModulesCumulativeTimeSpent')::int+
								Module_Audiences.Cumulative_Time_Spent)::text::jsonb)
								end
								
            			FROM   Module_Audiences            				
            				where Module_Audiences.Module_ID = par_moduleid
							and Module_Audiences.User_Id in (select User_Id from t$tblinputuserids )
							and User_Preference.User_Id in (select User_Id from t$tblinputuserids );
						
						
                         raise notice 'User_Preference %','user preference update completed';

            IF par_canDeleteCertificate = 1 THEN
                /* 16. User_Certificates */
                INSERT INTO public.user_certificates_deleted (user_certificate_id, user_id, certificate_type, certificate_entity_id, certificate_image_url, issuing_authority, course_accreditation_name, issued_on, valid_until, updated_on, metadata, certificate_pdf_url)
                SELECT
                    user_certificate_id, user_certificates.user_id, certificate_type, certificate_entity_id, certificate_image_url, issuing_authority, course_accreditation_name, issued_on, valid_until, var_now, metadata, certificate_pdf_url
                    FROM public.user_certificates
                    INNER JOIN t$tblinputuserids
                        ON t$tblinputuserids.user_id = user_certificates.user_id
                    WHERE user_certificates.certificate_entity_id = par_moduleId AND user_certificates.certificate_type = 1;
                /* Certificate_Type 1 is for INTERNAL_MODULE */
                DELETE FROM public.user_certificates
                USING t$tblinputuserids
                    WHERE user_certificates.certificate_entity_id = par_moduleId AND user_certificates.certificate_type = 1 AND t$tblinputuserids.user_id = user_certificates.user_id
                /* Certificate_Type 1 is for INTERNAL_MODULE */
                ;
            END IF;
            /* 17. Mark Quizzes draft if there are no submissions post delete */
            UPDATE public.quizzes
            SET quiz_status = 1,
            /* DRAFT */
            is_published = false
            FROM t$tblmoduleactivities
                WHERE t$tblmoduleactivities.activity_id = quizzes.quiz_id AND t$tblmoduleactivities.activity_type_id = 3 AND (SELECT
                    COUNT(1)
                    FROM public.quiz_participants
                    WHERE quiz_participants.quiz_id = quizzes.quiz_id AND quiz_participants.participant_status = 2
                /* Participant_Status 2 is for SUBMITTED */
                ) = 0
                /* Activity Id 3 is for QUIZ */
            ;
            /* 18. Mark Assignment draft if there are no submissions post delete */
            UPDATE public.assignments
            SET assignment_status = 1
            /* DRAFT */
            FROM t$tblmoduleactivities
                WHERE t$tblmoduleactivities.activity_id = assignments.assignment_id AND t$tblmoduleactivities.activity_type_id = 2 AND (SELECT
                    COUNT(1)
                    FROM public.assignment_participants
                    WHERE assignment_participants.assignment_id = assignments.assignment_id AND assignment_participants.participant_status IN (2, 4, 7)
                /* Participant_Status 2,4,7 is for SUBMITTED, SUBMITTED_AND_GRADED AND SUBMITTED_AND_GRADED_BY_MANAGER */
                ) = 0
                /* Activity Id 2 is for ASSIGNMENT */
            ;
            /* capture response tokens */
                                     raise notice 'surveyresponsetokens %','surveyresponsetokens insert';

            
            INSERT INTO t$surveyresponsetokens
            			SELECT distinct Audience_Metadata->'webhookResponse'->'form_response'->>'token'
            			FROM Module_Audiences
            			INNER JOIN t$tblinputuserids
            				on t$tblinputuserids.User_Id = Module_Audiences.User_Id
            			WHERE Module_Audiences.Module_ID = par_moduleid
            			AND Audience_Metadata is json
            			AND  Audience_Metadata->'webhookResponse'->'form_response'->'token' is not null;
                                                 raise notice 'surveyresponsetokens %','surveyresponsetokens insert completed';

            IF par_isUnenrollment <> 1 THEN
                /* Update the module_audience table with changed due date */
                                                     raise notice 'Module_Audiences %','Module_Audiences update';

                
                UPDATE Module_Audiences
                				SET Is_Complete = false,
                					Completed_On = null,
                					Started_On = null,
                					Completion_Percentage = 0,
                					Updated_On = now(),
                					Cumulative_Time_Spent = 0,
                					Pass_Percentage = NULL,
                					Average_Score = NULL,
                					Completion_Due_Date = 
									case when par_isautoreset = 1 and var_resetDelayInDays is not null then
									 now() +  interval   ' 1 day'  * var_resetDelayInDays
									else
									 Module_Audiences.Completion_Due_Date
									END,									
                					Audience_Metadata = 
                						CASE WHEN var_moduleType = 1 then 
										jsonb_set(Audience_Metadata, '{isTrainerCompletion}', 'false'::jsonb)
                						ELSE 
										case when Audience_Metadata->'webhookResponse' is not null
										then jsonb_set(Audience_Metadata,'{webhookResponse}',null)
										else null
										end 
                						END
                					
                				FROM  t$tblinputuserids
                					where t$tblinputuserids.User_Id = Module_Audiences.User_Id
                				and Module_Audiences.Module_ID = par_moduleid;
                
                                                                    raise notice 'Module_Audiences %','Module_Audiences update completed';

            END IF;

            IF par_isUnenrollment = 1 THEN
                INSERT INTO public.module_audiences_deleted (module_id, user_id, completion_due_date, published_on, is_complete, completed_on, updated_on, is_replay_accessible, participant_duration, participation_log, audience_metadata, completion_percentage, cumulative_time_spent, enrollment_type, started_on, last_accessed_on, average_score)
                SELECT
                    module_id, module_audiences.user_id, completion_due_date, published_on, is_complete, completed_on, updated_on, is_replay_accessible, participant_duration, participation_log, audience_metadata, completion_percentage, cumulative_time_spent, enrollment_type, started_on, last_accessed_on, average_score
                    FROM public.module_audiences
                    INNER JOIN t$tblinputuserids
                        ON t$tblinputuserids.user_id = module_audiences.user_id
                    WHERE module_audiences.module_id = par_moduleId;
                DELETE FROM public.module_audiences AS ma
                USING t$tblinputuserids
                    WHERE ma.module_id = par_moduleId AND t$tblinputuserids.user_id = ma.user_id;
                DELETE FROM public.module_audiences_archive AS maa
                USING t$tblinputuserids
                    WHERE maa.module_id = par_moduleId AND t$tblinputuserids.user_id = maa.user_id;
            END IF;
            
        END;
    END IF;
    OPEN p_refcur FOR
    SELECT
        var_error;
    OPEN p_refcur_2 FOR
    SELECT DISTINCT
        assignment_id
        FROM t$assignmentidstoremovenotifications;
    OPEN p_refcur_3 FOR
    SELECT DISTINCT
        blob_url
        FROM t$blobassetstodelete;
    OPEN p_refcur_4 FOR
    SELECT DISTINCT
        token
        FROM t$surveyresponsetokens;
    
    
   
    
END;
$function$
;