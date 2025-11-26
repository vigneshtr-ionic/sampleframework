CREATE OR REPLACE PROCEDURE public.deletedocumentactivities(IN par_activityids text)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_whereconditionforactivity_id text;
begin
    begin
        /*
        [7807 - severity critical - postgresql does not support explicit transaction management commands such as begin tran, save tran in functions. convert your source code manually.]
        begin transaction
        */
        if (par_activityids is not null and lower(par_activityids) <> lower('')) then
            /* drop table if exists #tempactivities */
            create temporary table t$tempactivities
            (activity_id integer);
            insert into t$tempactivities
            select
                value
                from string_split(par_activityids, ',');
            var_whereconditionforactivity_id := 'where activity_id in (' || par_activityids || ')';
            call public.deletelearneractivityanalytics(par_activityids);
            call public.inserttodeletedtable('document_activity_details', var_whereconditionforactivity_id);
            delete from public.document_activity_details
            using t$tempactivities
                where t$tempactivities.activity_id = document_activity_details.activity_id;
            call public.inserttodeletedtable('document_activity_pages', var_whereconditionforactivity_id);
            delete from public.document_activity_pages
            using t$tempactivities
                where t$tempactivities.activity_id = document_activity_pages.activity_id;
            call public.inserttodeletedtable('module_activities_mapping', var_whereconditionforactivity_id);
            delete from public.module_activities_mapping
            using t$tempactivities
                where t$tempactivities.activity_id = module_activities_mapping.activity_id;
            call public.inserttodeletedtable('activities', var_whereconditionforactivity_id);
            delete from public.activities
            using t$tempactivities
                where t$tempactivities.activity_id = activities.activity_id;
        end if;
        /*
        [7615 - severity critical - your code ends a transaction inside a block with exception handlers. revise your code to move transaction control to the application side and try again.]
        commit transaction
        */
        exception
            when others then
                /*
                [7811 - severity critical - postgresql doesn't support the @@trancount function. review the converted code to make sure that the user-defined function produces the same results as the source code.]
                if(@@trancount > 0)
                	  rollback transaction;
                */
                raise;
    end;
    /*
    
    drop table if exists t$tempactivities;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;