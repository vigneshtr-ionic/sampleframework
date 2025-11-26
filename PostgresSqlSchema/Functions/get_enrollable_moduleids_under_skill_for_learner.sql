CREATE OR REPLACE FUNCTION public.get_enrollable_moduleids_under_skill_for_learner(par_userid integer, par_skillid integer)
 RETURNS TABLE(module_id integer)
 LANGUAGE plpgsql
AS $function$
/* DIS-3563 - Learner navigation to skill modules pages should default to Explore as needed */
DECLARE
    var_UnenrolledModuleIds TEXT DEFAULT '';
BEGIN
    SELECT
        string_agg(CAST (modules.module_id AS TEXT), ',')
        INTO var_UnenrolledModuleIds
        FROM public.modules
        WHERE skill_id = COALESCE(par_skillId, skill_id) AND modules.module_id NOT IN (SELECT
            module_audiences.module_id
            FROM public.module_audiences
            WHERE user_id = par_userId);
    CREATE TEMPORARY TABLE t$tblexplorablemoduleids
    (module_id INTEGER NOT NULL);

    IF LENGTH(var_UnenrolledModuleIds) > 0 THEN
        
        INSERT INTO t$tblexplorablemoduleids (module_id)
       		SELECT public.assess_module_accessibility_for_learners(var_UnenrolledModuleIds, par_userId );
    END IF;
    return query
    SELECT
        t$tblexplorablemoduleids.module_id
        FROM t$tblexplorablemoduleids;

    
    DROP TABLE IF EXISTS t$tblexplorablemoduleids;

END;
$function$
;