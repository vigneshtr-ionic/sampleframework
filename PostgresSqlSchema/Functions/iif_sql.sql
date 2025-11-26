CREATE OR REPLACE FUNCTION public.iif_sql(boolean, anyelement, anyelement)
 RETURNS anyelement
 LANGUAGE sql
 IMMUTABLE PARALLEL SAFE
AS $function$
 select case $1 when true then $2 else $3 end 
$function$
;