CREATE OR REPLACE FUNCTION public.reopen_module(par_moduleid integer)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
/* -- */
DECLARE
    var_moduleConsumptionCount INTEGER;
    var_moduleState INTEGER;
BEGIN
    BEGIN
        
        var_moduleConsumptionCount := (SELECT
            COUNT(*)
            FROM public.module_activities_mapping AS map
            JOIN public.learner_activity_analytics AS laa
                ON map.activity_id = laa.activity_id
            WHERE module_id = par_moduleId);

        IF var_moduleConsumptionCount > 0 THEN
            var_moduleState := 3;
        ELSE
            var_moduleState := 1;
        END IF;
        UPDATE public.modules
        SET module_state = var_moduleState, updated_on = CURRENT_TIMESTAMP
            WHERE module_id = par_moduleId;
       
        return      
            var_moduleState;
        
    END;
END;
$function$
;