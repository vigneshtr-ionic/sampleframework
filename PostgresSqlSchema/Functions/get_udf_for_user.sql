CREATE OR REPLACE FUNCTION public.get_udf_for_user(par_user_id integer)
 RETURNS TABLE(user_id integer, field_name text, feild_value text)
 LANGUAGE plpgsql
 PARALLEL SAFE
AS $function$
declare
	    
	
begin
	return query
	select udf_summary.user_id, x.*
from udf_summary, jsonb_each_text(to_jsonb(udf_summary)) as x(feild_id,Field_Value)
	where udf_summary.user_id=par_user_id  and Field_Value is not null
	and feild_id in (
	select
		 columnname       
        from (select
             
            case
                when lower(field_type) = lower('string') then 'field_value_' || field_id::varchar
                else 'list_item_value_' || cast (field_id as varchar(10))
            end 
			
            as columnname
            from public.organisation_meta_data_definitions
	)
	);
end;
$function$
;