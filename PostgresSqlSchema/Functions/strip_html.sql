CREATE OR REPLACE FUNCTION public.strip_html(par_htmltext text)
 RETURNS text
 LANGUAGE plpgsql
AS $function$
declare
    var_start integer;
    var_end integer;
    var_length integer;
begin

    var_start := strpos(par_htmltext, '<');
	--raise notice '%', substr(par_htmltext,var_start+1);
	-- No straight way to find closing '>', doing and substring and then adding the starting position
	var_end := strpos(substr(par_htmltext,var_start),'>')+ var_start;
    --raise notice '%', var_end;
    var_length := ((var_end - var_start) )::int;
	--raise notice '%', var_length;
	raise notice 'html is %', par_htmltext;
    while var_start > 0 and var_end > 0 and var_length > 0 loop
        par_htmltext := overlay(par_htmltext placing '' from var_start for var_length);
		raise notice '%', par_htmltext;
        var_start := strpos(par_htmltext, '<');
		raise notice 'start is %', var_start;
		
        var_end := strpos( substr(par_htmltext,var_start), '>')+var_start ; 
		
		raise notice 'end is %', var_end;
        var_length := ((var_end - var_start) )::int;
		raise notice 'length is %', var_length;
    end loop;
    return ltrim(rtrim(par_htmltext));
end;
$function$
;