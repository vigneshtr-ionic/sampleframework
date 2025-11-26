CREATE OR REPLACE FUNCTION public.get_activitity_details_for_module(par_moduleid integer, par_adminuserid integer DEFAULT 0)
 RETURNS TABLE(activityid integer, activityname character varying, activitytypeid integer, mappingmetadata json, volume integer, usercount integer, completioncount integer, inprogresscount integer, notstartedcount integer)
 LANGUAGE plpgsql
AS $function$

DECLARE
    var_allowedUserIdsForAdminAccessCount INTEGER;
    var_Query TEXT;
BEGIN
   
    CREATE TEMPORARY TABLE t$tblalloweduserids
    (user_id INTEGER);
    CREATE TEMPORARY TABLE t$tblactivityusers
    (activity_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL);
    CREATE TEMPORARY TABLE t$tblactivityusercount
    (activity_id INTEGER,
        usercount INTEGER);
    CREATE TEMPORARY TABLE t$tblactivityprogress
    (group_id VARCHAR(50),
        user_id INTEGER,
        iscompleted INTEGER,
        isinprogress INTEGER,
        isnotstarted INTEGER);
    CREATE TEMPORARY TABLE t$tblactivitygroups
    (activity_id INTEGER,
        group_id VARCHAR(50));
    CREATE TEMPORARY TABLE t$tblbaseactivities
    (activity_id INTEGER,
        group_id VARCHAR(50));
    CREATE TEMPORARY TABLE t$tblactivityanalytics
    (group_id VARCHAR(50),
        completioncount INTEGER,
        inprogresscount INTEGER);
    var_allowedUserIdsForAdminAccessCount := (SELECT
        COUNT(user_id)
        FROM public.get_allowed_userids_for_admin_access(par_adminUserId));

    IF var_allowedUserIdsForAdminAccessCount > 0 THEN
        INSERT INTO t$tblalloweduserids
        SELECT
            user_id
            FROM public.get_allowed_userids_for_admin_access(par_adminUserId);
    END IF;
if   var_allowedUserIdsForAdminAccessCount > 0 THEN
insert into t$tblactivityusers
select Activity_Id,Module_Audiences.User_Id from
Module_Audiences 
inner join t$tblalloweduserids on Module_Audiences.User_Id = t$tblalloweduserids.User_Id        
inner join Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
where Module_Audiences.Module_Id = par_moduleid;
ELSE 
insert into t$tblactivityusers
select Activity_Id,Module_Audiences.User_Id from
Module_Audiences 
inner join Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
where Module_Audiences.Module_Id = par_moduleid ;
end if;


    INSERT INTO t$tblactivityusercount
    SELECT
        activity_id, COUNT(user_id)
        FROM t$tblactivityusers
        GROUP BY activity_id;
    
    insert into t$tblactivitygroups
    select
    Activity_Id,
    Mapping_Meta_Data->>'groupId'
    from
    Module_Activities_Mapping
    where Module_Id = @moduleId
    and Mapping_Meta_Data is not null and Mapping_Meta_Data is json;
    
    INSERT INTO t$tblbaseactivities
    SELECT
        MIN(activity_id), group_id
        FROM t$tblactivitygroups
        GROUP BY group_id;
    INSERT INTO t$tblactivityprogress
    SELECT DISTINCT
        (SELECT
            group_id
            FROM t$tblactivitygroups
            WHERE activity_id = t$tblactivityusers.activity_id
            LIMIT 1) AS group_id, t$tblactivityusers.user_id, 1 AS iscompleted, NULL AS isinprogress, NULL AS isnotstarted
        FROM t$tblactivityusers
        INNER JOIN public.learner_activity_completion
            ON t$tblactivityusers.activity_id = learner_activity_completion.activity_id AND t$tblactivityusers.user_id = learner_activity_completion.user_id;
    INSERT INTO t$tblactivityprogress
    SELECT DISTINCT
        t$tblactivitygroups.group_id, t$tblactivityusers.user_id, NULL AS iscompleted, 1 AS isinprogress, NULL AS isnotstarted
        FROM t$tblactivityusers
        INNER JOIN t$tblactivitygroups
            ON t$tblactivityusers.activity_id = t$tblactivitygroups.activity_id
        INNER JOIN public.learner_activity_analytics
            ON t$tblactivityusers.activity_id = learner_activity_analytics.activity_id AND t$tblactivityusers.user_id = learner_activity_analytics.user_id
        LEFT OUTER JOIN t$tblactivityprogress
            ON LOWER(t$tblactivitygroups.group_id) = LOWER(t$tblactivityprogress.group_id) AND t$tblactivityusers.user_id = t$tblactivityprogress.user_id
        WHERE t$tblactivityprogress.user_id IS NULL;
    INSERT INTO t$tblactivityanalytics
    SELECT
        group_id, SUM(iscompleted) AS completioncount, SUM(isinprogress) AS inprogresscount
        FROM t$tblactivityprogress
        GROUP BY group_id;
    return query
    SELECT
        activities.activity_id AS activityid, activity_name AS activityname, activity_type_id AS activitytypeid, (SELECT
            json_agg(temp_1)
            FROM (SELECT
                t$tblbaseactivities.group_id) AS temp_1) AS mappingmetadata, activity_volume AS volume, t$tblactivityusercount.usercount, COALESCE(completioncount, 0) AS completioncount, COALESCE(inprogresscount, 0) AS inprogresscount, COALESCE(t$tblactivityusercount.usercount, 0) - (COALESCE(completioncount, 0) + COALESCE(inprogresscount, 0)) AS notstartedcount
        FROM t$tblbaseactivities
        INNER JOIN public.activities
            ON t$tblbaseactivities.activity_id = activities.activity_id
        INNER JOIN t$tblactivityusercount
            ON t$tblbaseactivities.activity_id = t$tblactivityusercount.activity_id
        LEFT OUTER JOIN t$tblactivityanalytics
            ON LOWER(t$tblbaseactivities.group_id) = LOWER(t$tblactivityanalytics.group_id);
 
    
    DROP TABLE IF EXISTS t$tblalloweduserids;
   
    
    DROP TABLE IF EXISTS t$tblactivityusers;
   
    
    DROP TABLE IF EXISTS t$tblactivityusercount;
   
    
    DROP TABLE IF EXISTS t$tblactivityprogress;
   
    DROP TABLE IF EXISTS t$tblactivitygroups;
    
    
    DROP TABLE IF EXISTS t$tblbaseactivities;
   
    
    DROP TABLE IF EXISTS t$tblactivityanalytics;
   
END;
$function$
;