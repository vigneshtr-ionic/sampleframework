CREATE OR REPLACE FUNCTION public.check_if_user_partof_cohort(par_userid integer, par_udfjson text)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
declare
    var_uniquefieldidscount integer default (select
        count(distinct field_id)
        from tbludfs$checkifuserpartofcohort);
begin
    create temporary table tbludfs$checkifuserpartofcohort
    (field_id integer,
        list_item_id integer);
    
    insert into tbludfs$checkifuserpartofcohort
    select udfjson->>'fieldid', udfjson->>'listitemid' from (
		select jsonb_array_elements(udfjson::jsonb));

    drop table if exists tbludfs$checkifuserpartofcohort;
    return (case
        when exists (select
            1
            from tbludfs$checkifuserpartofcohort as udfs
            inner join public.organisation_meta_data_definitions as omdd
                on omdd.field_id = udfs.field_id and lower(omdd.field_type) = lower('list')
            inner join public.user_meta_data as umd
                on umd.field_id = udfs.field_id and umd.field_value = udfs.list_item_id
            where umd.user_id = par_userid
            having lower((string_agg(concat(cast (udfs.field_id as varchar(50)), ':', cast (udfs.list_item_id as varchar(50))), '#') within group (order by udfs.field_id nulls first, udfs.list_item_id nulls first))) = lower((string_agg(concat(cast (umd.field_id as varchar(50)), ':', cast (umd.field_value as varchar(50))), '#') within group (order by udfs.field_id nulls first, udfs.list_item_id nulls first))) and (count(distinct udfs.field_id) = var_uniquefieldidscount)) then 1
        else 0
    end);
end;
$function$
;