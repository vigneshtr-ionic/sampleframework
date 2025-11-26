CREATE OR REPLACE PROCEDURE public.delete_assignment_activities(IN par_activityids text)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_questionids text default '';
    var_assignment_context_type integer default 2;
    var_whereconditionforactivity_id text;
    var_whereconditionforassignmentactivity_id text;
    var_whereconditionforquestionid text;
    var_whereconditionforgradebook_components text;
begin
    begin
     
        if (par_activityids is not null and lower(par_activityids) <> lower('')) then
            /* drop table if exists #tempactivities */
            create temporary table t$tempactivities
            (activity_id integer);
            /* drop table if exists #tempquestions */
            create temporary table t$tempquestions
            (question_id integer);
            insert into t$tempactivities
            select
                value
                from string_split(par_activityids, ',');
            /* related questionid for the activities */
            var_questionids := (select distinct
                string_agg(question_id::varchar(20), ',')
                from public.question_collection
                inner join t$tempactivities
                    on t$tempactivities.activity_id = question_context_id and question_context_type = var_assignment_context_type);
            insert into t$tempquestions
            select
                value
                from string_split(var_questionids, ',');
            var_whereconditionforactivity_id := 'where activity_id in (' || par_activityids || ')';
            var_whereconditionforassignmentactivity_id := 'where assignment_id in (' || par_activityids || ')';
            var_whereconditionforquestionid := 'where question_id in (' || var_questionids || ')';
            var_whereconditionforgradebook_components := 'where component_id in (' || par_activityids || ') and component_type = 1';
            call public.deletelearneractivityanalytics(par_activityids);
            call public.inserttodeletedtable('gradebook_components', var_whereconditionforgradebook_components);
            delete from public.gradebook_components
            using t$tempactivities
                where t$tempactivities.activity_id = component_id and component_type = 1;
            call public.inserttodeletedtable('question_user_responses', var_whereconditionforquestionid);
            delete from public.question_user_responses
            using t$tempquestions
                where t$tempquestions.question_id = question_user_responses.question_id;
            call public.inserttodeletedtable('question_collection', var_whereconditionforquestionid);
            delete from public.question_collection
            using t$tempquestions
                where t$tempquestions.question_id = question_collection.question_id;
            call public.inserttodeletedtable('assignment_rubrics', var_whereconditionforquestionid);
            delete from public.assignment_rubrics
            using t$tempquestions
                where t$tempquestions.question_id = assignment_rubrics.question_id;
            call public.inserttodeletedtable('assignment_participants', var_whereconditionforassignmentactivity_id);
            delete from public.assignment_participants
            using t$tempactivities
                where t$tempactivities.activity_id = assignment_participants.assignment_id;
            call public.inserttodeletedtable('assignments', var_whereconditionforassignmentactivity_id);
            delete from public.assignments
            using t$tempactivities
                where t$tempactivities.activity_id = assignment_id;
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
   
    
    drop table if exists t$tempquestions;
  
end;
$procedure$
;