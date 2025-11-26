CREATE OR REPLACE FUNCTION public.get_current_skill_proficiency_level_for_lxp(
	par_assessmentscore numeric
)
RETURNS integer
LANGUAGE 'plpgsql'
AS $function$          
	declare var_computedprof int = 0;
begin

    if par_assessmentscore >= 90
    then 
        var_computedprof := 5;
    elsif par_assessmentscore >= 70
    then 
        var_computedprof := 4;
    elsif par_assessmentscore >= 50
    then 
        var_computedprof := 3;
    elsif par_assessmentscore >= 30
    then 
        var_computedprof := 2;
    elsif par_assessmentscore >= 10
    then 
        var_computedprof := 1;
    end if;

    return var_computedprof;
end;
$function$;