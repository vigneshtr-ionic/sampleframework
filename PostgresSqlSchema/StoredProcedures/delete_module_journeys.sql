CREATE OR REPLACE PROCEDURE public.delete_module_journeys(IN par_moduleid text)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_whereconditionformodule_id text;
    var_journeymodulekeys text default '';
    var_whereconditionforjourneymodulekeys text;
begin
    begin
     
        drop table if exists t$tempjourneys ;
        create temporary table t$tempjourneys
        (journey_id integer);
        var_whereconditionformodule_id := 'where module_id = ' || par_moduleid;
        /* delete the module from journeys */
        insert into t$tempjourneys
        select distinct
            journey_id as journeyid
            from public.journey_mandatory_learning
            where learning_item_id = par_moduleid::integer and learning_item_type = 1;
        var_journeymodulekeys := (select distinct
            string_agg(journey_module_key::text, ',')
            from public.journey_modules
            where module_id = par_moduleid::integer);
        var_whereconditionforjourneymodulekeys := 'where journey_module_key in (' || var_journeymodulekeys || ')';
        call public.insert_to_deleted_table('journey_user_module_sequencing', var_whereconditionforjourneymodulekeys);
        delete from public.journey_user_module_sequencing
        using public.journey_modules
            where journey_modules.module_id = par_moduleid::integer and journey_modules.journey_module_key = journey_user_module_sequencing.journey_module_key;
        call public.insert_to_deleted_table('journey_modules', var_whereconditionformodule_id);
        delete from public.journey_modules
            where module_id = par_moduleid::integer;
     
        exception
            when others then
               
                raise;
    end;
   
    
    drop table if exists t$tempjourneys;
   
end;
$procedure$
;