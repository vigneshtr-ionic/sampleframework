CREATE OR REPLACE PROCEDURE public.delete_quiz_activities(IN par_activityids text)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_whereconditionforquizactivity_id text;
    var_whereconditionforactivity_id text;
    var_whereconditionforgradebook_components text;
begin
    begin
        
        if (par_activityids is not null and lower(par_activityids) <> lower('')) then
            /* drop table if exists #tempactivities */
            create temporary table t$tempactivities
            (activity_id integer);
            insert into t$tempactivities
            select
                value
                from string_split(par_activityids, ',');
            var_whereconditionforquizactivity_id := 'where quiz_id in (' || par_activityids || ')';
            var_whereconditionforactivity_id := 'where activity_id in (' || par_activityids || ')';
            var_whereconditionforgradebook_components := 'where component_id in (' || par_activityids || ') and component_type = 1';
            call public.deletelearneractivityanalytics(par_activityids);
            call public.inserttodeletedtable('gradebook_components', var_whereconditionforgradebook_components);
            delete from public.gradebook_components
            using t$tempactivities
                where t$tempactivities.activity_id = component_id and component_type = 1;
            call public.inserttodeletedtable('quiz_participants_past_attempts', var_whereconditionforquizactivity_id);
            delete from public.quiz_participants_past_attempts
            using t$tempactivities
                where t$tempactivities.activity_id = quiz_participants_past_attempts.quiz_id;
            call public.inserttodeletedtable('quiz_participant_answers_past_attempts', var_whereconditionforquizactivity_id);
            delete from public.quiz_participant_answers_past_attempts
            using t$tempactivities
                where t$tempactivities.activity_id = quiz_participant_answers_past_attempts.quiz_id;
            call public.inserttodeletedtable('quiz_participants', var_whereconditionforquizactivity_id);
            delete from public.quiz_participants
            using t$tempactivities
                where t$tempactivities.activity_id = quiz_participants.quiz_id;
            call public.inserttodeletedtable('quiz_participant_answers', var_whereconditionforquizactivity_id);
            delete from public.quiz_participant_answers
            using t$tempactivities
                where t$tempactivities.activity_id = quiz_participant_answers.quiz_id;
            call public.inserttodeletedtable('quiz_question_objects', var_whereconditionforquizactivity_id);
            delete from public.quiz_question_objects
            using t$tempactivities
                where t$tempactivities.activity_id = quiz_question_objects.quiz_id;
            call public.inserttodeletedtable('quizzes', var_whereconditionforquizactivity_id);
            delete from public.quizzes
            using t$tempactivities
                where t$tempactivities.activity_id = quizzes.quiz_id;
            call public.inserttodeletedtable('module_activities_mapping', var_whereconditionforactivity_id);
            delete from public.module_activities_mapping
            using t$tempactivities
                where t$tempactivities.activity_id = module_activities_mapping.activity_id;
            call public.inserttodeletedtable('activities', var_whereconditionforactivity_id);
            delete from public.activities
            using t$tempactivities
                where t$tempactivities.activity_id = activities.activity_id;
        end if;
        
      
        exception
            when others then
              
                raise;
    end;
  
    
    drop table if exists t$tempactivities;
   
end;
$procedure$
;