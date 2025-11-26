CREATE OR REPLACE FUNCTION public.delete_users(par_userids text, par_isk12 integer)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
declare
    var_adminuserid integer;
    var_whereconditionforuser_id text;
    var_whereconditionforparticipant_id text;
    var_whereconditionforstudent_parent_mapping text;
    var_whereconditionforstudent_user_id text;
    var_whereconditionforjourney_id text;
    var_whereconditionforcreated_by text;
    var_whereconditionformember_id text;
    var_whereconditionforadmin_user_id text;
    var_whereconditionforuser_idormanager_id text;
    var_whereconditionforparticipant_user_id text;
    var_whereconditionfordownloaded_by text;
    var_whereconditionforview_id text;
    var_whereconditionforattachment_id text;
    var_whereconditionforuploaded_by text;
    var_whereconditionformodulebatchinstructor text;
    var_whereconditionforevaluatoruserid text;
    var_whereconditionforevaluateeuserid text;
begin
    begin
      
        create temporary table tbluserids$deleteusers
        (userid integer);
        insert into tbluserids$deleteusers
        select  unnest(STRING_TO_ARRAY(par_userids,','))::int;
        var_adminuserid := (select
            user_id
            from public.users
            where user_id not in (select
                userid
                from tbluserids$deleteusers) and (lower(user_contexts) like lower('%3%') or lower(user_contexts) like lower('%7%'))
            limit 1);
        var_whereconditionforuser_id := 'where user_id in (' || par_userids || ')';
        var_whereconditionforparticipant_id := 'where participant_id in (' || par_userids || ')';
        var_whereconditionforstudent_parent_mapping := 'where student_user_id in (' || par_userids || ') or parent_user_id in (' || par_userids || ')';
        var_whereconditionforstudent_user_id := 'where student_user_id in (' || par_userids || ')';
        var_whereconditionforjourney_id := 'where journey_id in (select journey_id from  learner_journeys where created_by in (' || par_userids || '))';
        var_whereconditionforcreated_by := 'where created_by in (' || par_userids || ')';
        var_whereconditionformember_id := 'where member_id in (' || par_userids || ')';
        var_whereconditionforadmin_user_id := 'where admin_user_id in (' || par_userids || ')';
        var_whereconditionforuser_idormanager_id := 'where user_id in (' || par_userids || ') or manager_id in (' || par_userids || ')';
        var_whereconditionforparticipant_user_id := 'where participant_user_id in (' || par_userids || ')';
        var_whereconditionfordownloaded_by := 'where downloaded_by in (' || par_userids || ')';
        var_whereconditionforview_id := 'where view_id in (select view_id from buzzpost_views where user_id in (' || par_userids || '))';
        var_whereconditionforattachment_id := 'where attachment_id in (select attachment_id from file_attachments where uploaded_by in (' || par_userids || '))';
        var_whereconditionforuploaded_by := 'where uploaded_by in (' || par_userids || ')';
        var_whereconditionformodulebatchinstructor := 'where instructor_user_id in (' || par_userids || ')';
        var_whereconditionforevaluatoruserid := 'where evaluator_user_id in (' || par_userids || ')';
        var_whereconditionforevaluateeuserid := 'where evaluatee_user_id in (' || par_userids || ')';
        update public.programs
        set program_created_by = var_adminuserid
            where program_created_by in (select
                userid
                from tbluserids$deleteusers);
        update public.modules
        set module_author = var_adminuserid
            where module_author in (select
                userid
                from tbluserids$deleteusers);
        update public.module_batches
        set created_by = var_adminuserid
            where created_by in (select
                userid
                from tbluserids$deleteusers);
        update public.skills
        set skill_created_by = var_adminuserid
            where skill_created_by in (select
                userid
                from tbluserids$deleteusers);
       
        update question_user_responses 
		set user_response_metadata = jsonb_set(user_response_metadata,'{gradedByUserId}',var_adminuserid::text::jsonb)
		where
        	user_response_metadata is not null
        	and user_response_metadata is json        	
        	and (user_response_metadata->>'gradedByUserId')::int in (select userid from tbluserids$deleteusers);
       
        if par_isk12 = 1 then
            /* check if user has created courses and transfer ownership */
            update public.courses
            set course_created_by = var_adminuserid
                where course_created_by in (select
                    userid
                    from tbluserids$deleteusers);
            /* check if user has created batches and transfer ownership */
            update public.batches
            set batch_created_by = var_adminuserid
                where batch_created_by in (select
                    userid
                    from tbluserids$deleteusers);
            update public.lesson_topics
            set topic_created_by = var_adminuserid
                where topic_created_by in (select
                    userid
                    from tbluserids$deleteusers);
            update public.lessons
            set lesson_created_by = var_adminuserid
                where lesson_created_by in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('batches_user_mapping', var_whereconditionforuser_id);
            delete from public.batches_user_mapping
                where user_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('course_user_mapping', var_whereconditionforuser_id);
            delete from public.course_user_mapping
                where user_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('learner_class_participation', var_whereconditionforparticipant_id);
            delete from public.learner_class_participation
                where participant_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('student_parent_mapping', var_whereconditionforstudent_parent_mapping);
            delete from public.student_parent_mapping
                where student_user_id in (select
                    userid
                    from tbluserids$deleteusers) or parent_user_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('gradebook_custom_component_student_scores', var_whereconditionforstudent_user_id);
            delete from public.gradebook_custom_component_student_scores
                where student_user_id in (select
                    userid
                    from tbluserids$deleteusers);
        else
            update public.teams
            set created_by = var_adminuserid
                where created_by in (select
                    userid
                    from tbluserids$deleteusers);
            update public.document_activity_details
            set created_by = var_adminuserid
                where created_by in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('learner_module_summary', var_whereconditionforuser_id);
            delete from public.learner_module_summary
                where user_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('learner_skill_analytics', var_whereconditionforuser_id);
            delete from public.learner_skill_analytics
                where user_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('module_nomination_invitees', var_whereconditionforuser_id);
            delete from public.module_nomination_invitees
                where user_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('module_audiences', var_whereconditionforuser_id);
            delete from public.module_audiences
                where user_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('user_certificates', var_whereconditionforuser_id);
            delete from public.user_certificates
                where user_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('module_batch_instructors', var_whereconditionformodulebatchinstructor);
            delete from public.module_batch_instructors
                where instructor_user_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('participant_activity_engagement_analytics', var_whereconditionforparticipant_id);
            delete from public.participant_activity_engagement_analytics
                where participant_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('skill_users_mapping', var_whereconditionforuser_id);
            delete from public.skill_users_mapping
                where user_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('journey_user_module_sequencing', var_whereconditionforjourney_id);
            delete from public.journey_user_module_sequencing
                where journey_id in (select
                    journey_id
                    from public.learner_journeys
                    where created_by in (select
                        userid
                        from tbluserids$deleteusers));
            call public.insert_to_deleted_table('journey_modules', var_whereconditionforjourney_id);
            delete from public.journey_modules
                where journey_id in (select
                    journey_id
                    from public.learner_journeys
                    where created_by in (select
                        userid
                        from tbluserids$deleteusers));
            call public.insert_to_deleted_table('journey_users', var_whereconditionforjourney_id);
            delete from public.journey_users
                where journey_id in (select
                    journey_id
                    from public.learner_journeys
                    where created_by in (select
                        userid
                        from tbluserids$deleteusers));
            delete from public.journey_user_summary
                where journey_id in (select
                    journey_id
                    from public.learner_journeys
                    where created_by in (select
                        userid
                        from tbluserids$deleteusers));
            call public.insert_to_deleted_table('learner_journeys', var_whereconditionforcreated_by);
            delete from public.learner_journeys
                where created_by in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('team_members', var_whereconditionformember_id);
            delete from public.team_members
                where member_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('user_managers', var_whereconditionforuser_idormanager_id);
            delete from public.user_managers
                where user_id in (select
                    userid
                    from tbluserids$deleteusers) or manager_id in (select
                    userid
                    from tbluserids$deleteusers);
            call public.insert_to_deleted_table('admin_user_data_access_restrictions', var_whereconditionforadmin_user_id);
            delete from public.admin_user_data_access_restrictions
                where admin_user_id in (select
                    userid
                    from tbluserids$deleteusers);
        end if;
        update public.quizzes
        set quiz_author = var_adminuserid
            where quiz_author in (select
                userid
                from tbluserids$deleteusers);
        update public.assignments
        set created_by = var_adminuserid
            where created_by in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('feedback_responses', var_whereconditionforuser_id);
        delete from public.feedback_responses
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('leaderboard_log', var_whereconditionforuser_id);
        delete from public.leaderboard_log
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('leaderboard', var_whereconditionforuser_id);
        delete from public.leaderboard
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('learner_activity_analytics', var_whereconditionforuser_id);
        delete from public.learner_activity_analytics
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('learner_activity_completion', var_whereconditionforuser_id);
        delete from public.learner_activity_completion
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('activity_view_log', var_whereconditionforuser_id);
        delete from public.activity_view_log
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('quiz_participant_answers', var_whereconditionforparticipant_user_id);
        delete from public.quiz_participant_answers
            where participant_user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('quiz_participants', var_whereconditionforparticipant_user_id);
        delete from public.quiz_participants
            where participant_user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('user_device_notification_register', var_whereconditionforuser_id);
        delete from public.user_device_notification_register
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('user_content_download_log', var_whereconditionfordownloaded_by);
        delete from public.user_content_download_log
            where downloaded_by in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('user_meta_data', var_whereconditionforuser_id);
        delete from public.user_meta_data
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('user_preference', var_whereconditionforuser_id);
        delete from public.user_preference
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('user_password_history', var_whereconditionforuser_id);
        delete from public.user_password_history
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('user_password_log', var_whereconditionforuser_id);
        delete from public.user_password_log
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('user_sessions', var_whereconditionforuser_id);
        delete from public.user_sessions
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('user_sessions_archived', var_whereconditionforuser_id);
        delete from public.user_sessions_archived
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('user_product_permissions', var_whereconditionforuser_id);
        delete from public.user_product_permissions
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('notifications', var_whereconditionforuser_id);
        delete from public.notifications
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('buzzpost_comments', var_whereconditionforview_id);
        delete from public.buzzpost_comments
            where view_id in (select
                view_id
                from public.buzzpost_views
                where user_id in (select
                    userid
                    from tbluserids$deleteusers));
        call public.insert_to_deleted_table('buzzpost_views', var_whereconditionforuser_id);
        delete from public.buzzpost_views
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('buzzpost_audience', var_whereconditionforuser_id);
        delete from public.buzzpost_audience
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('assignment_participants', var_whereconditionforparticipant_user_id);
        delete from public.assignment_participants
            where participant_user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('question_user_responses', var_whereconditionforuser_id);
        delete from public.question_user_responses
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('file_attachment_pages', var_whereconditionforattachment_id);
        delete from public.file_attachment_pages
            where attachment_id in (select
                attachment_id
                from public.file_attachments
                where uploaded_by in (select
                    userid
                    from tbluserids$deleteusers));
        call public.insert_to_deleted_table('file_attachments', var_whereconditionforuploaded_by);
        delete from public.file_attachments
            where uploaded_by in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('password_reset_link_audit_log', var_whereconditionforuser_id);
        delete from public.password_reset_link_audit_log
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('journey_users', var_whereconditionforuser_id);
        delete from public.journey_users
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        delete from public.journey_user_summary
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('wallet_transactions', var_whereconditionforuser_id);
        delete from public.wallet_transactions
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('wallet_user_allocations', var_whereconditionforuser_id);
        delete from public.wallet_user_allocations
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('user_restricted_devices', var_whereconditionforuser_id);
        delete from public.user_restricted_devices
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('learning_context_user_mapping', var_whereconditionforuser_id);
        delete from public.learning_context_user_mapping
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        delete from public.metrics_value
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        /* will be removed once we migrated to metrics 2.0 */
        
		if exists(select 1 from information_schema.tables where table_schema = current_schema() and table_name = 'metrics_summary') then
            delete from metrics_summary
                where user_id in (select
                    userid
                    from tbluserids$deleteusers);
        end if;
        delete from public.udf_summary
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        delete from public.live_session_to_entity_module_audiences
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        /* coaching tables -- */
        create temporary table t$coachingsessions
        (coachingid integer);
        insert into t$coachingsessions
        select
            coaching_id
            from public.coaching_sessions
            where coach_user_id in (select
                userid
                from tbluserids$deleteusers) or coachee_user_id in (select
                userid
                from tbluserids$deleteusers);
        delete from public.coaching_skill_mapping
            where coaching_id in (select
                coachingid
                from t$coachingsessions);
        delete from public.coaching_attachments
            where coaching_id in (select
                coachingid
                from t$coachingsessions);
        delete from public.coaching_module_mapping
            where coaching_id in (select
                coachingid
                from t$coachingsessions);
        delete from public.coaching_sessions
            where coaching_id in (select
                coachingid
                from t$coachingsessions);
        /* coaching tables -- */
        /* ---ojt tables--- */
        delete from public.ojt_attempts
            where evaluatee_id in (select
                userid
                from tbluserids$deleteusers);
        delete from public.ojt_audience_summary
            where audience_user_id in (select
                userid
                from tbluserids$deleteusers);
        delete from public.ojt_durations
            where evaluatee_id in (select
                userid
                from tbluserids$deleteusers);
        delete from public.ojt_responses_histories
            where evaluator_user_id in (select
                userid
                from tbluserids$deleteusers) or
                evaluatee_user_id in (select
                userid
                from tbluserids$deleteusers);
        /* -----------ojt tables ends------- */
        /* - evaluations delete start */
        /* - deleting for evalutaion type 1 (module evaluation), type 2 (360 degree) ,type 3 (standalone) and type 4 (journey). we will delete the response since the user no longer available in the system. */
        /* - we will delete the response and audience records. */
        call public.insert_to_deleted_table('evaluation_responses', var_whereconditionforevaluatoruserid);
        delete from public.evaluation_responses
        using public.evaluations
            where evaluation_type in (1, 2, 3, 4) and evaluator_user_id in (select
                userid
                from tbluserids$deleteusers) and evaluation_responses.evaluation_id = evaluations.evaluation_id;
        call public.insert_to_deleted_table('evaluation_responses', var_whereconditionforevaluateeuserid);
        delete from public.evaluation_responses
        using public.evaluations
            where evaluation_type in (2, 5) and evaluatee_user_id in (select
                userid
                from tbluserids$deleteusers) and evaluation_responses.evaluation_id = evaluations.evaluation_id;
        call public.insert_to_deleted_table('evaluation_audiences', var_whereconditionforevaluatoruserid);
        delete from public.evaluation_audiences
        using public.evaluations
            where evaluation_type in (1, 2, 3, 4) and evaluator_user_id in (select
                userid
                from tbluserids$deleteusers) and evaluation_audiences.evaluation_id = evaluations.evaluation_id;
        /* deleting evaluation type 2 (360 degree) */
        delete from public.evaluation_audiences_import
        using public.evaluations
            where (evaluation_type = 2 and evaluator_user_id in (select
                userid
                from tbluserids$deleteusers) or evaluatee_user_id in (select
                userid
                from tbluserids$deleteusers)) and evaluation_audiences_import.evaluation_id = evaluations.evaluation_id;
        call public.insert_to_deleted_table('evaluation_audiences', var_whereconditionforevaluateeuserid);
        delete from public.evaluation_audiences
        using public.evaluations
            where evaluation_type in (2, 5) and evaluatee_user_id in (select
                userid
                from tbluserids$deleteusers) and evaluation_audiences.evaluation_id = evaluations.evaluation_id;
        /* - evaluations delete end */

		-- esignature audit delete
		delete from e_signature_audit_logs
		where learner_id in (select userid from tbluserids$deleteusers);

        delete from public.leaderboard_redemption_log
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        /* proctored tables */
        delete from public.user_facialimage
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        /* skill assessment of users table */
        delete from public.skill_user_assessments
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        /* user skill proficiency table */
        delete from public.user_skill_progress
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        /* user career progression table */
        delete from public.user_career_progression
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        /* artifact_audiences table */
        call public.insert_to_deleted_table('artifact_audiences', var_whereconditionforuser_id);
        delete from public.artifact_audiences
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        call public.insert_to_deleted_table('users', var_whereconditionforuser_id);
        delete from public.users
            where user_id in (select
                userid
                from tbluserids$deleteusers);
        return var_adminuserid;
        exception
            when others then
                
                raise;
                
    end;
    
    
    drop table if exists t$coachingsessions;
   drop table if exists tbluserids$deleteusers;
end;
$function$
;