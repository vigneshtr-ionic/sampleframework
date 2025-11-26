CREATE OR REPLACE PROCEDURE public.delete_user_defined_field(IN par_fieldid integer)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_wherecondition text;
    var_contextid integer default 0;
    var_contextcount integer default 0;
begin
    begin
        
        var_wherecondition := 'where field_id = ' || cast (par_fieldid as varchar(20));
        call public.inserttodeletedtable('module_user_defined_field_associations', var_wherecondition);
        delete from public.module_user_defined_field_associations
            where field_id = par_fieldid;
        call public.inserttodeletedtable('udfs_mapping_field_value_associations', var_wherecondition);
        delete from public.udfs_mapping_field_value_associations
            where field_id = par_fieldid;
        call public.inserttodeletedtable('admin_user_data_access_restrictions', var_wherecondition);
        delete from public.admin_user_data_access_restrictions
            where field_id = par_fieldid;
        call public.inserttodeletedtable('user_defined_fields_list_master', var_wherecondition);
        delete from public.user_defined_fields_list_master
            where field_id = par_fieldid;
        call public.inserttodeletedtable('user_meta_data', var_wherecondition);
        delete from public.user_meta_data
            where field_id = par_fieldid;
        call public.inserttodeletedtable('organisation_meta_data_definitions', var_wherecondition);
        delete from public.organisation_meta_data_definitions
            where field_id = par_fieldid;
        var_contextid := (select
            context_id
            from public.entity_user_defined_field_associations
            where context_type = 4 and field_id = par_fieldid
            limit 1);
        var_contextcount := (select
            count(distinct field_id)
            from public.entity_user_defined_field_associations
            where context_type = 4 and context_id = var_contextid);

        if (var_contextcount = 1) then
            delete from public.content_provider_permissions
                where rule_id = var_contextid;
        end if;
        call public.inserttodeletedtable('entity_user_defined_field_associations', var_wherecondition);
        delete from public.entity_user_defined_field_associations
            where field_id = par_fieldid;
            
        call public.update_udfassociation_setting_on_udfdeletion(par_fieldid)
      
        exception
            when others then
               
                raise;
    end;
end;
$procedure$
;