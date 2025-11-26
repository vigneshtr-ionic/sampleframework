CREATE OR REPLACE FUNCTION public.max_of_two(par_value1 bigint, par_value2 bigint)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
/* ============================================= */
/* author:      arun jayaraman */
/* create date: 22nd march 2021 */
/* description: gets max between two values */
/* ============================================= */
/* add the parameters for the function here */
begin
    if par_value1 > par_value2 then
        return par_value1;
    end if;
    return coalesce(par_value2, par_value1);
end;
$function$
;