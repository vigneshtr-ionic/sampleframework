CREATE OR REPLACE PROCEDURE public.delete_module(IN par_moduleid integer)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_modulestate_draft integer default 1;
    var_moduletype_live integer default 2;
    var_moduletype_classroom integer default 4;
    var_usercertificatetypes_internal_module integer default 1;
    var_moduleactivityids text default '';
    var_candeletelearneranalytics numeric(1, 0) default 0;
    var_modulereopened boolean;
    var_moduletype integer;
    var_modulestate integer;
    var_str_moduleid varchar(20);
    var_whereconditionformodule_id text;
    var_whereconditionforcertificate_id text;
begin
    
        
        
    
        select module_type into var_moduletype        			  
        		from modules where module_id  = par_moduleid;
	 select 
        			   module_state into var_modulestate
        	
        		from modules where module_id  = par_moduleid;
	 select 
        			    case when module_metadata is json  then (module_metadata->>'isReopened')::boolean else false end  into var_modulereopened
        		from modules where module_id  = par_moduleid;
	
       
        var_str_moduleid := par_moduleid::varchar(20);
        var_whereconditionformodule_id := 'where module_id = ' || var_str_moduleid;
        var_whereconditionforcertificate_id := 'where certificate_type = ' || cast (var_usercertificatetypes_internal_module as varchar(20)) || ' and certificate_entity_id = ' || var_str_moduleid;
        call public.insert_to_deleted_table('module_tag_mapping', var_whereconditionformodule_id);
        delete from public.module_tag_mapping
            where module_id = par_moduleid;
        call public.insert_to_deleted_table('module_user_defined_field_associations', var_whereconditionformodule_id);
        delete from public.module_user_defined_field_associations
            where module_id = par_moduleid;
        call public.delete_module_dependencies(par_moduleid);

        if (var_modulestate <> var_modulestate_draft or var_modulereopened = true or var_moduletype in (var_moduletype_live, var_moduletype_classroom)) then
            call public.insert_to_deleted_table('module_audiences', var_whereconditionformodule_id);
            delete from public.module_audiences
                where module_id = par_moduleid;
        end if;
        /* related activities for the module */
        var_moduleactivityids := (select distinct
            string_agg(activities.activity_id::varchar(20), ',')
            from public.activities
            inner join public.module_activities_mapping
                on activities.activity_id = module_activities_mapping.activity_id and module_activities_mapping.module_id = par_moduleid);

        if (var_moduleactivityids is not null and lower(var_moduleactivityids) <> lower('')) then
            call public.delete_module_activities(var_moduleactivityids);
        end if;
        call public.delete_module_buzzposts(var_str_moduleid);
        call public.delete_module_journeys(var_str_moduleid);
        call public.delete_module_evaluations(var_str_moduleid);
        call public.insert_to_deleted_table('user_certificates', var_whereconditionforcertificate_id);
        delete from public.user_certificates
            where certificate_type = var_usercertificatetypes_internal_module and certificate_entity_id = par_moduleid;
		--Delete notification mapped to the module
		delete from custom_email_notification where module_id = par_moduleid;
        call public.update_coaching_progress(null, par_moduleid, null, 1); /* for deletemodule - only moduleid is required */
		
		if var_moduletype = 1 then -- applicable only for selfpacedmodules

        -- delete from e_signature_audit_logs
        delete from e_signature_audit_logs el
        using e_signature_entity_mappings em
        where el.e_signature_mapping_id = em.id
          and el.signature_id = em.signature_id
          and em.entity_id = par_moduleid
          and em.entity_type = var_moduletype;

        -- delete from e_signature_entity_mappings
        delete from e_signature_entity_mappings
        where entity_id = par_moduleid
          and entity_type = var_moduletype;

    	end if;
		
        /* reduce the module count in skills table */
        update public.skills
        set skill_modules_count = skill_modules_count - 1
        from public.modules
            where skills.skill_id = modules.skill_id and modules.module_id = par_moduleid;
        call public.insert_to_deleted_table('modules', var_whereconditionformodule_id);
        delete from public.modules
            where module_id = par_moduleid;
       
        exception
            when others then
             
                raise;
  
end;
$procedure$
;