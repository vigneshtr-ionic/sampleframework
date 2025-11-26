CREATE OR REPLACE FUNCTION public.get_current_skill_proficiency(par_targetprof integer, par_skillscore integer)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
declare
    var_computedprof numeric(18, 2) default null;
begin
    if (par_targetprof is null or par_skillscore is null) then
        var_computedprof := null;
    else
        if par_skillscore > 50 then
            var_computedprof := par_targetprof - (100.0 - par_skillscore) / 100.0;
        else
            if par_skillscore > 25 then
                var_computedprof := par_targetprof - 0.5 - (50.0 - par_skillscore) / 50.0;
            else
                if par_skillscore > 0 then
                    var_computedprof := 1 + ((par_targetprof - 2) / 25.0) * par_skillscore;
                end if;
            end if;
        end if;
    end if;
    return var_computedprof;
end;
$function$
;