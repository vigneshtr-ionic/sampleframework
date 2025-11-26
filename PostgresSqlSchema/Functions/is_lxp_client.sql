CREATE OR REPLACE FUNCTION public.is_lxp_client()
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_settings__system_configuration integer DEFAULT 42;
    var_islxpclient boolean DEFAULT false;
BEGIN
    -- Set var_islxpclient to true if the condition is met
    PERFORM 1
    FROM application_settings
    CROSS JOIN LATERAL 
        json_array_elements_text((setting_value::json)->'clientProducts') cp
    WHERE setting_value IS json 
      AND setting_id = var_settings__system_configuration 
      AND cp.value IN ('lxppro', 'lxpgrowth');
    
    -- Check if the condition was met and set var_islxpclient accordingly
    IF FOUND THEN
        var_islxpclient := true;
    END IF;

    RETURN var_islxpclient;
END;
$function$
;