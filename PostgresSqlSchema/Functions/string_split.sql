CREATE OR REPLACE FUNCTION public.string_split(input text, delimiter text)
 RETURNS TABLE(value integer)
 LANGUAGE plpgsql
 PARALLEL SAFE
AS $function$
begin
    return query
    select  unnest(STRING_TO_ARRAY(input, delimiter))::int as value;
end;
$function$
;