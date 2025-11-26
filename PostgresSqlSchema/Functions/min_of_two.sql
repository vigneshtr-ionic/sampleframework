CREATE OR REPLACE FUNCTION public.min_of_two(par_value1 bigint, par_value2 bigint)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
/* ============================================= */
/* author:      bharani deepan */
/* create date: 22nd Feb 2024 */
/* description: gets min between two values */
/* ============================================= */
/* add the parameters for the function here */
begin
    if par_value1 < par_value2 then
        return par_value1;
    end if;
    return coalesce(par_value2, par_value1);
end;
$function$
;