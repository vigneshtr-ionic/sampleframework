CREATE OR REPLACE FUNCTION public.is_numeric(any_value character varying)
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$
declare
    is_numeric boolean default false;
begin
    BEGIN
        PERFORM any_value::numeric;
        is_numeric := true;
    EXCEPTION WHEN others THEN
        is_numeric := false;
    END;
    
    RETURN is_numeric;
end;
$function$
;