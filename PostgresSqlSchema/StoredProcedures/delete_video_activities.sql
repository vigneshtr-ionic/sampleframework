CREATE OR REPLACE PROCEDURE public.delete_video_activities(IN par_activityids text)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_questionids text default '';
    var_video_context_type integer default 1;
    var_whereconditionforactivity_id text;
    var_whereconditionforquestionid text;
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
                string_agg(question_id::varchar, ',')
                from public.question_collection
                inner join t$tempactivities
                    on t$tempactivities.activity_id = question_context_id and question_context_type = var_video_context_type);
            insert into t$tempquestions
            select
                value
                from string_split(var_questionids, ',');
            var_whereconditionforactivity_id := 'where activity_id in (' || par_activityids || ')';

            var_whereconditionforquestionid := 'where question_id in (' || var_questionids || ')';
            call public.delete_learner_activity_analytics(par_activityids);
		
			raise notice 'var_whereconditionforquestionid %', var_whereconditionforquestionid;
	
            call public.insert_to_deleted_table('question_user_responses', var_whereconditionforquestionid);
            delete from public.question_user_responses
            using t$tempquestions
                where t$tempquestions.question_id = question_user_responses.question_id;
            call public.insert_to_deleted_table('question_collection', var_whereconditionforquestionid);
            delete from public.question_collection
            using t$tempquestions
                where t$tempquestions.question_id = question_collection.question_id;
            call public.insert_to_deleted_table('activity_view_log', var_whereconditionforactivity_id);
            delete from public.activity_view_log
            using t$tempactivities
                where t$tempactivities.activity_id = activity_view_log.activity_id;
            call public.insert_to_deleted_table('document_activity_details', var_whereconditionforactivity_id);
            delete from public.document_activity_details
            using t$tempactivities
                where t$tempactivities.activity_id = document_activity_details.activity_id;
            call public.insert_to_deleted_table('document_activity_pages', var_whereconditionforactivity_id);
            delete from public.document_activity_pages
            using t$tempactivities
                where t$tempactivities.activity_id = document_activity_pages.activity_id;
            call public.insert_to_deleted_table('module_activities_mapping', var_whereconditionforactivity_id);
            delete from public.module_activities_mapping
            using t$tempactivities
                where t$tempactivities.activity_id = module_activities_mapping.activity_id;
            call public.insert_to_deleted_table('activities', var_whereconditionforactivity_id);
            delete from t$tempactivities
            using public.activities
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