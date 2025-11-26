CREATE OR REPLACE PROCEDURE public.delete_document_activities(IN par_activityids text)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_whereconditionforactivity_id text;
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
            var_whereconditionforactivity_id := 'where activity_id in (' || par_activityids || ')';
            call public.delete_learner_activity_analytics(par_activityids);
            call public.insert_to_deleted_table('document_activity_details', var_whereconditionforactivity_id);
            delete from public.document_activity_details
            using t$tempactivities
                where t$tempactivities.activity_id = document_activity_details.activity_id;
            call public.inserttodeletedtable('document_activity_pages', var_whereconditionforactivity_id);
            delete from public.document_activity_pages
            using t$tempactivities
                where t$tempactivities.activity_id = document_activity_pages.activity_id;
            call public.insert_to_deleted_table('module_activities_mapping', var_whereconditionforactivity_id);
            delete from public.module_activities_mapping
            using t$tempactivities
                where t$tempactivities.activity_id = module_activities_mapping.activity_id;
            call public.insert_to_deleted_table('activities', var_whereconditionforactivity_id);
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