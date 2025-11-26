CREATE OR REPLACE FUNCTION public.is_go_one_module(par_moduleid integer)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
declare
    var_isgo1module integer default 0;
begin
    
    
    select 	
	(p.meta_data->'isgoonemodule')::int into var_isgo1module from modules
    	inner join mooc_partners p on p.partner_id = (module_metadata->'modulecoursetype')::int
    	where module_type = 1
    	and module_metadata is not null and module_metadata <> '' and module_metadata is json
    	and p.meta_data is not null and p.meta_data <> '' and p.meta_data is json and modules.module_id = @moduleid;
    return var_isgo1module;
end;
$function$
;