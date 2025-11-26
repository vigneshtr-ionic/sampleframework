CREATE OR REPLACE PROCEDURE public.get_user_defined_fields_details(INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
begin
    open p_refcur for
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
$procedure$
;