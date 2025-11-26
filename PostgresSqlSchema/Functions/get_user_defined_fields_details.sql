CREATE OR REPLACE FUNCTION public.get_user_defined_fields_details()
 RETURNS TABLE(field_id integer, fieldname text, fieldtype text, is_mandatory boolean, allowedvaluesjson json, valuesjson text)
 LANGUAGE plpgsql
AS $function$
begin
    return query
    select
        field_id as fieldid, field_name as fieldname, field_type as fieldtype, is_mandatory as ismandatory,
        case
            when lower(field_type) = lower('list') then (select
                json_agg(temp_1)
                from (select
                    field_id, list_item_id, list_item_value
                    from public.user_defined_fields_list_master
                    where field_id = organisation_meta_data_definitions.field_id
                    order by list_item_value nulls first) as temp_1)
        end as allowedvaluesjson, null as valuesjson
        from public.organisation_meta_data_definitions;
end;
$function$
;