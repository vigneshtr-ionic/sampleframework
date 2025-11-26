CREATE OR REPLACE FUNCTION public.get_target_learning_hours_for_lxp(par_assessment_score NUMERIC(18,2))         
RETURNS NUMERIC(18,2)         
LANGUAGE plpgsql
AS $function$
DECLARE   
	const_application_settings__system_configuration INT = 42;
    var_base_learning_hours INT;
    var_current_proficiency_level INT;
    var_target_learning_hours NUMERIC(18,2) := NULL;
BEGIN   
    SELECT 
        (setting_value::jsonb -> 'lxpConfigurations' -> 'defaults' ->> 'baseLearningHours')::INT
    INTO var_base_learning_hours
    FROM application_settings 
    WHERE setting_id = const_application_settings__system_configuration AND jsonb_typeof(setting_value::jsonb) = 'object';

    var_current_proficiency_level := (SELECT public.get_current_skill_proficiency_level_for_lxp(par_assessment_score));

    IF var_current_proficiency_level = 0 THEN
        var_target_learning_hours := ((10 - par_assessment_score) / 10.0) * var_base_learning_hours;
    ELSIF var_current_proficiency_level = 1 THEN
        var_target_learning_hours := ((30 - par_assessment_score) / 20.0) * var_base_learning_hours;
    ELSIF var_current_proficiency_level = 2 THEN
        var_target_learning_hours := ((50 - par_assessment_score) / 20.0) * var_base_learning_hours;
    ELSIF var_current_proficiency_level = 3 THEN
        var_target_learning_hours := ((70 - par_assessment_score) / 20.0) * var_base_learning_hours;
    ELSIF var_current_proficiency_level = 4 THEN
        var_target_learning_hours := ((90 - par_assessment_score) / 20.0) * var_base_learning_hours;
    END IF;

    RETURN var_target_learning_hours;
END;
$function$;
