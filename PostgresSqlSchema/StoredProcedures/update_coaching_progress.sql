CREATE OR REPLACE PROCEDURE public.update_coaching_progress(IN par_coachingids text DEFAULT NULL::text, IN par_moduleid integer DEFAULT NULL::integer, IN par_userid integer DEFAULT NULL::integer, IN par_isdelete numeric DEFAULT 0)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    var_coachingIdsSet TEXT;
BEGIN
    var_coachingIdsSet := par_coachingIds;

    IF (par_coachingIds IS NULL) THEN
        IF (par_IsDelete = 1) THEN
            SELECT STRING_AGG(DISTINCT
                        cm.coaching_id::text ,',')
                        FROM public.coaching_module_mapping AS cm
                        JOIN public.coaching_sessions AS cs
                            ON cs.coaching_id = cm.coaching_id
                        WHERE  cm.module_id = par_ModuleId and cs.is_completed = false AND cs.is_coaching_accepted = true AND cs.coaching_accepted_date IS NOT NULL
                INTO var_coachingIdsSet;
        ELSE
           select STRING_AGG(DISTINCT
                        cm.coaching_id::text ,',')
                        FROM public.coaching_module_mapping AS cm
                        JOIN public.coaching_sessions AS cs
                            ON cs.coaching_id = cm.coaching_id
                        WHERE cm.module_id = par_ModuleId AND cs.is_completed = false AND cs.coachee_user_id = par_UserId AND cs.is_coaching_accepted = true AND cs.coaching_accepted_date IS NOT NULL
                INTO var_coachingIdsSet;
        END IF;

        IF (par_IsDelete = 1 AND par_ModuleId IS NOT NULL) THEN
            DELETE FROM public.coaching_module_mapping
                WHERE module_id = par_ModuleId;
            DELETE FROM public.kpi_cohorts_module_groups
                WHERE module_id = par_ModuleId;
        END IF;
    END IF;
    CREATE TEMPORARY TABLE t$tmpcoachingids
    (coachingid INTEGER);
    CREATE TEMPORARY TABLE t$tmpcoachingdetails
    (coachingid INTEGER,
        modulescount INTEGER,
        modulescompleted INTEGER);
    INSERT INTO t$tmpcoachingids
    SELECT
        CAST (value AS INTEGER)
        FROM string_split(var_coachingIdsSet, ',');
    INSERT INTO t$tmpcoachingdetails (coachingid, modulescount, modulescompleted)
    SELECT
        cs.coaching_id, COUNT(COALESCE(cmm.module_id, 0)) AS modulecount, MIN(COALESCE(CAST (ma.is_complete AS INTEGER), 0)) AS modulescompleted
        FROM public.coaching_sessions AS cs
        JOIN t$tmpcoachingids AS tmpcs
            ON cs.coaching_id = tmpcs.coachingid
        LEFT OUTER JOIN public.coaching_module_mapping AS cmm
            ON cs.coaching_id = cmm.coaching_id
        LEFT OUTER JOIN public.module_audiences AS ma
            ON ma.module_id = cmm.module_id AND ma.is_complete = true AND ma.user_id = cs.coachee_user_id
        GROUP BY cs.coaching_id
        ORDER BY cs.coaching_id DESC NULLS LAST;
    UPDATE public.coaching_sessions AS cs
    SET is_completed = true
    FROM t$tmpcoachingdetails AS tmpcs
        WHERE cs.coaching_id = tmpcs.coachingid AND tmpcs.modulescompleted = 1 AND cs.is_completed <> true AND cs.is_coaching_accepted = false AND cs.coaching_accepted_date IS NOT NULL;
    UPDATE public.coaching_sessions AS cs
    SET is_completed = true
    FROM t$tmpcoachingdetails AS tmpcs
        WHERE cs.coaching_id = tmpcs.coachingid AND tmpcs.modulescount = 0 AND cs.is_completed <> true AND cs.is_coaching_accepted = true AND cs.coaching_accepted_date IS NOT NULL;
  
    
    DROP TABLE IF EXISTS t$tmpcoachingids;
   
    
   
END;
$procedure$
;