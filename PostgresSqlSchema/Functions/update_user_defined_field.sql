CREATE OR REPLACE FUNCTION public.update_user_defined_field(par_fieldid integer, par_fieldtype character varying, par_fieldname character varying, par_ismandatory numeric)
 RETURNS TABLE(listitemid integer, listitemvalue character varying)
 LANGUAGE plpgsql
AS $function$
declare
    var_currentfieldtype varchar(100);
    var_wherecondition text;
begin
    begin
        
        create temporary table insertedlistitems$updateuserdefinedfield
        (listitemid integer,
            listitemvalue varchar(1000));
        var_currentfieldtype := (select
            field_type
            from public.organisation_meta_data_definitions
            where field_id = par_fieldid);
        update public.organisation_meta_data_definitions
        set field_name = par_fieldname, field_type = par_fieldtype, is_mandatory = par_ismandatory, updated_on = timezone('utc', current_timestamp(6))
            where field_id = par_fieldid;

        if lower(var_currentfieldtype) != lower(par_fieldtype) then
            if lower(par_fieldtype) = lower('string') then
                update public.user_meta_data
                set field_value = (select
                    list_item_value
                    from public.user_defined_fields_list_master
                    where field_id = par_fieldid and list_item_id = user_meta_data.field_value::integer)
                    where field_id = par_fieldid and lower(field_value) != lower('');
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
            else
                if lower(par_fieldtype) = lower('list') then
                    with ins_stat (listitemid, listitemvalue)
                    as (insert into public.user_defined_fields_list_master (field_id, list_item_value, list_item_condition, updated_on)
                    select distinct
                        par_fieldid, field_value, '', timezone('utc', current_timestamp(6))
                        from public.user_meta_data
                        where field_id = par_fieldid and lower(field_value) != lower('')
                    returning list_item_id, list_item_value)
                    insert into insertedlistitems$updateuserdefinedfield (listitemid, listitemvalue)
                    select
                        *
                        from ins_stat;
                    update public.user_meta_data
                    set field_value = (select
                        list_item_id
                        from public.user_defined_fields_list_master
                        where field_id = par_fieldid and lower(list_item_value) = lower(user_meta_data.field_value))
                        where field_id = par_fieldid and lower(field_value) != lower('');
                    return query
                    select
                        listitemid, listitemvalue
                        from insertedlistitems$updateuserdefinedfield;
					drop table if exists insertedlistitems$updateuserdefinedfield;	
                end if;
            end if;
        end if;
       
        exception
            when others then
                
                raise;
                
    end;
end;
$function$
;