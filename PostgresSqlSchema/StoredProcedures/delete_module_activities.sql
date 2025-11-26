CREATE OR REPLACE PROCEDURE public.delete_module_activities(IN par_moduleactivityids text)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_activitytype_digitalwhiteboard integer default 1;
    var_activitytype_assignment integer default 2;
    var_activitytype_quiz integer default 3;
    var_activitytype_video integer default 8;
    var_activitytype_interactive integer default 9;
    var_activitytype_flashcard integer default 12;
    var_quizactivityids text default '';
    var_assignmentactivityids text default '';
    var_flashcardactivityids text default '';
    var_videoactivityids text default '';
    var_documentactivityids text default '';
    var_interactiveactivityids text default '';
    var_whereconditionforactivity_id text;
begin
    begin
       
        create temporary table t$tempactivitydetails
        (activity_id integer,
            activity_type integer);

        if (par_moduleactivityids is not null and lower(par_moduleactivityids) <> lower('')) then
            insert into t$tempactivitydetails
            select
                activities.activity_id, activities.activity_type_id
                from public.activities
                where activities.activity_id in (select
                    value
                    from string_split(par_moduleactivityids, ','));
            var_quizactivityids := (select distinct
                string_agg(activity_id::varchar(20), ',')
                from t$tempactivitydetails
                where activity_type = var_activitytype_quiz);
            var_assignmentactivityids := (select distinct
                string_agg(activity_id::varchar(20), ',')
                from t$tempactivitydetails
                where activity_type = var_activitytype_assignment);
            var_flashcardactivityids := (select distinct
                string_agg(activity_id::varchar(20), ',')
                from t$tempactivitydetails
                where activity_type = var_activitytype_flashcard);
            var_videoactivityids := (select distinct
                string_agg(activity_id::varchar(20), ',')
                from t$tempactivitydetails
                where activity_type = var_activitytype_video);
            var_documentactivityids := (select distinct
                string_agg(activity_id::varchar(20), ',')
                from t$tempactivitydetails
                where activity_type = var_activitytype_digitalwhiteboard);
            var_interactiveactivityids := (select distinct
                string_agg(activity_id::varchar(20), ',')
                from t$tempactivitydetails
                where activity_type = var_activitytype_interactive);

            if (var_quizactivityids is not null and lower(var_quizactivityids) <> lower('')) then
                call public.deletequizactivities(var_quizactivityids);
            end if;

            if (var_assignmentactivityids is not null and lower(var_assignmentactivityids) <> lower('')) then
                call public.deleteassignmentactivities(var_assignmentactivityids);
            end if;

            if (var_flashcardactivityids is not null and lower(var_flashcardactivityids) <> lower('')) then
                call public.deleteflashcardactivities(var_flashcardactivityids);
            end if;

            if (var_videoactivityids is not null and lower(var_videoactivityids) <> lower('')) then
                call public.delete_video_activities(var_videoactivityids);
            end if;

            if (var_documentactivityids is not null and lower(var_documentactivityids) <> lower('')) then
                call public.delete_document_activities(var_documentactivityids);
            end if;

            if (var_interactiveactivityids is not null and lower(var_interactiveactivityids) <> lower('')) then
                call public.delete_interactive_activities(var_interactiveactivityids);
            end if;
            /* for all activityids */
            var_whereconditionforactivity_id := 'where activity_id in (' || par_moduleactivityids || ')';
            call public.delete_learner_activity_analytics(par_moduleactivityids);
            call public.insert_to_deleted_table('module_activities_mapping', var_whereconditionforactivity_id);
            delete from public.module_activities_mapping
            using t$tempactivitydetails
                where t$tempactivitydetails.activity_id = module_activities_mapping.activity_id;
            call public.insert_to_deleted_table('activities', var_whereconditionforactivity_id);
            delete from public.activities
            using t$tempactivitydetails
                where t$tempactivitydetails.activity_id = activities.activity_id;
        end if;
       
       
        exception
            when others then
                
                raise;
    end;
   
    
    drop table if exists t$tempactivitydetails;
   
end;
$procedure$
;