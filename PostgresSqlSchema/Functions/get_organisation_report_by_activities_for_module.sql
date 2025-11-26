CREATE OR REPLACE FUNCTION public.get_organisation_report_by_activities_for_module(par_managerid integer, par_managertypeid integer, par_reporteetype integer, par_moduleid integer)
 RETURNS TABLE(activityid integer, activityname text, activitytypeid integer, usercount integer, completioncount integer, inprogresscount integer, notstartedcount integer)
 LANGUAGE plpgsql
AS $function$
BEGIN
 
    CREATE TEMPORARY TABLE t$cteusermanager
    (user_id INTEGER);
    CREATE TEMPORARY TABLE t$ctemoduleaudiences
    (module_id INTEGER,
        user_id INTEGER,
        completion_percentage DOUBLE PRECISION,
        is_complete NUMERIC(1, 0));
    CREATE TEMPORARY TABLE t$ctelearneractivitycompletion
    (activity_id INTEGER,
        user_id INTEGER);
    CREATE TEMPORARY TABLE t$ctelearneractivityanalytics
    (activity_id INTEGER,
        user_id INTEGER);
    WITH RECURSIVE cteusermanager
    AS (SELECT
        user_managers.user_id
        FROM public.user_managers
        INNER JOIN public.users
            ON user_managers.user_id = users.user_id
        WHERE manager_id = par_managerId AND manager_type_id = par_managerTypeId AND user_status IN (1, 3)
    UNION ALL
    SELECT
        user_managers.user_id
        FROM public.user_managers
        INNER JOIN cteusermanager
            ON user_managers.manager_id = cteusermanager.user_id
        INNER JOIN public.users
            ON user_managers.user_id = users.user_id
        WHERE user_managers.manager_id != par_managerId AND manager_type_id = par_managerTypeId AND par_reporteeType = 2 AND user_status IN (1, 3))
    INSERT INTO t$cteusermanager
    SELECT
        *
        FROM cteusermanager;
    INSERT INTO t$ctemoduleaudiences
    SELECT
        module_id, user_id, completion_percentage, is_complete
        FROM public.module_audiences
        WHERE user_id IN (SELECT
            user_id
            FROM t$cteusermanager) AND module_id = par_moduleId;
    INSERT INTO t$ctelearneractivitycompletion
    SELECT
        activity_id, user_id
        FROM public.learner_activity_completion
        WHERE user_id IN (SELECT
            user_id
            FROM t$cteusermanager) AND user_id IN (SELECT
            user_id
            FROM t$ctemoduleaudiences) AND is_complete = 1;
    INSERT INTO t$ctelearneractivityanalytics
    SELECT
        activity_id, user_id
        FROM public.learner_activity_analytics
        WHERE user_id IN (SELECT
            user_id
            FROM t$cteusermanager) AND user_id IN (SELECT
            user_id
            FROM t$ctemoduleaudiences);
return query    SELECT
        activities.activity_id AS activityid, activity_name AS activityname, activity_type_id AS activitytypeid, (SELECT
            COUNT(DISTINCT user_id)
            FROM t$ctemoduleaudiences) AS usercount, (SELECT
            COUNT(DISTINCT user_id)
            FROM t$ctelearneractivitycompletion
            WHERE activity_id = activities.activity_id) AS completioncount, (SELECT
            COUNT(DISTINCT user_id)
            FROM t$ctelearneractivityanalytics
            WHERE activity_id = activities.activity_id AND user_id NOT IN (SELECT
                user_id
                FROM t$ctelearneractivitycompletion
                WHERE activity_id = activities.activity_id)) AS inprogresscount, (SELECT
            COUNT(DISTINCT user_id)
            FROM t$ctemoduleaudiences
            WHERE user_id NOT IN (SELECT
                user_id
                FROM t$ctelearneractivityanalytics
                WHERE activity_id = activities.activity_id)) AS notstartedcount
        FROM public.activities
        INNER JOIN public.module_activities_mapping
            ON activities.activity_id = module_activities_mapping.activity_id
        WHERE module_id = par_moduleId;
   
    DROP TABLE IF EXISTS t$cteusermanager;
   
    
    DROP TABLE IF EXISTS t$ctemoduleaudiences;
    
    
    DROP TABLE IF EXISTS t$ctelearneractivitycompletion;
   
    
    DROP TABLE IF EXISTS t$ctelearneractivityanalytics;

END;
$function$
;