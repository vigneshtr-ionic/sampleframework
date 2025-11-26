CREATE OR REPLACE FUNCTION public.filter_user_ids(par_udffilterjson text, par_managerid integer, par_managertypeid integer, par_fetchnestedreportees numeric, par_userid integer, par_adminuserid integer, par_firstname character varying, par_lastname character varying, par_username character varying, par_email character varying, par_usercontexts character varying, par_userstatus integer, par_journeyid integer, par_includeinactiveusers numeric, par_searchtext character varying, par_journeyids text DEFAULT NULL::text, par_additionalfilterquery text DEFAULT NULL::text, par_userids text DEFAULT NULL::text, par_journeylaunchdatefilter text DEFAULT NULL::text, par_skillid integer DEFAULT 0, par_moduleid integer DEFAULT 0, par_teamfilterids text DEFAULT NULL::text)
 RETURNS TABLE(user_id integer)
 LANGUAGE plpgsql
AS $function$
/* -<<< Start of Script 1 >>>--- */
/* - */
/* - filename: SqlSchema/Procedures/dbo.FilterUserIds.StoredProcedure.sql */
/* - */
#variable_conflict use_column
DECLARE
    var_Query TEXT;
    var_UdfFilterQuery TEXT;
    var_isLaunchedDateFilterAvailable INTEGER;
    var_managerUserStatus INTEGER;
    var_udfFilterCount INTEGER;
    
    
    
BEGIN
    /* DROP TABLE IF EXISTS #tblFilteredUserIds */
    /* DROP TABLE IF EXISTS #tblJourneyLaunchDateFilter */
    /* DROP TABLE IF EXISTS #tblUserGroupsIds */

    par_firstname := REPLACE(par_firstname, '''', '''''');
    par_lastname := REPLACE(par_lastname, '''', '''''');
    par_username := REPLACE(par_username, '''', '''''');
    par_email := REPLACE(par_email, '''', '''''');
    par_searchtext := REPLACE(par_searchtext, '''', '''''');
    par_udffilterjson := REPLACE(par_udffilterjson, '''', '''''');


	select count(1) into var_udfFilterCount from json_array_elements(par_udffilterjson::json) a ;
    var_isLaunchedDateFilterAvailable := 0;
    CREATE TEMPORARY TABLE t$tblfiltereduserids
    (user_id INTEGER);
    CREATE TEMPORARY TABLE t$tblusergroupsids
    (userid INTEGER);

    IF par_teamFilterIds IS NOT NULL AND LOWER(par_teamFilterIds) <> LOWER('[]') THEN
        
        INSERT INTO  t$tblusergroupsids
		SELECT Member_Id from
        		(Select value ,TM.* FROM json_array_elements_text(par_teamFilterIds) userGroupsTeamId
        		JOIN Team_Members TM ON TM.Team_Id = value::int
        		JOIN Teams T on T.Team_Id = TM.Team_Id
        		Where TM.Member_Status = 2
        		and TM.Member_Role = 1);
        		
        
    END IF;
    CREATE TEMPORARY TABLE t$tbljourneylaunchdatefilter
    (learnerlauncheddate DATE);
    
    IF par_journeylaunchdatefilter is not null and par_journeylaunchdatefilter is json then
    
    	INSERT INTO t$tbljourneylaunchdatefilter
    		select value as learnerLaunchedDate from json_array_elements(par_journeylaunchdatefilter::json); 
    	select count(1) into var_isLaunchedDateFilterAvailable from t$tbljourneylaunchdatefilter;
    END if;
    
    var_Query := '';

    IF par_managerId IS NOT NULL AND par_managerTypeId IS NOT NULL THEN
        var_managerUserStatus := (SELECT
            user_status
            FROM public.users
            WHERE user_id = par_managerId);

        IF COALESCE(par_fetchNestedReportees, 0) = 0 THEN
            var_Query := var_Query || '{insertQuery}
		select DISTINCT User_Id from User_Managers where Manager_Id = ' || CAST (par_managerId AS VARCHAR(10)) || ' and Manager_Type_Id = ' || CAST (par_managerTypeId AS VARCHAR(10)) || ' and (' || CAST (var_managerUserStatus AS VARCHAR(10)) || ' <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1)';
        ELSE
            var_Query := var_Query || '
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' || CAST (par_managerId AS VARCHAR(10)) || ' and Manager_Type_Id = ' || CAST (par_managerTypeId AS VARCHAR(10)) || ' and (' || CAST (var_managerUserStatus AS VARCHAR(10)) || ' <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1) and (User_Status <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' || CAST (par_managerId AS VARCHAR(10)) || ' and Manager_Type_Id = ' || CAST (par_managerTypeId AS VARCHAR(10)) || '
			and (' || CAST (var_managerUserStatus AS VARCHAR(10)) || ' <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1) and (User_Status <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
        END IF;
    ELSE
        IF par_managerId IS NOT NULL THEN
            var_managerUserStatus := (SELECT
                user_status
                FROM public.users
                WHERE user_id = par_managerId);

            IF COALESCE(par_fetchNestedReportees, 0) = 0 THEN
                var_Query := var_Query || '{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Id = ' || CAST (par_managerId AS VARCHAR(10)) || ' and (' || CAST (var_managerUserStatus AS VARCHAR(10)) || ' <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1)';
            ELSE
                var_Query := var_Query || '
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' || CAST (par_managerId AS VARCHAR(10)) || ' and (' || CAST (var_managerUserStatus AS VARCHAR(10)) || ' <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1) and (User_Status <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id  and User_Managers.Manager_Type_Id = cteUserManager.Manager_Type_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' || CAST (par_managerId AS VARCHAR(10)) || '
			and (' || CAST (var_managerUserStatus AS VARCHAR(10)) || ' <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1) and (User_Status <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
            END IF;
        ELSE
            IF par_managerTypeId IS NOT NULL THEN
                var_managerUserStatus := (SELECT
                    user_status
                    FROM public.users
                    WHERE user_id = par_managerId);

                IF COALESCE(par_fetchNestedReportees, 0) = 0 THEN
                    var_Query := var_Query || '{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Type_Id = ' || CAST (par_managerTypeId AS VARCHAR(10)) || ' and (' || CAST (var_managerUserStatus AS VARCHAR(10)) || ' <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1)';
                ELSE
                    var_Query := var_Query || '
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Type_Id = ' || CAST (par_managerTypeId AS VARCHAR(10)) || ' and (' || CAST (var_managerUserStatus AS VARCHAR(10)) || ' <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1) and (User_Status <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != cteUserManager.Manager_Id and Manager_Type_Id = ' || CAST (par_managerTypeId AS VARCHAR(10)) || '
			and (' || CAST (var_managerUserStatus AS VARCHAR(10)) || ' <> 2 or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1) and (User_Status <> 2 or or ' || CAST (COALESCE(par_includeInActiveUsers, 0) AS VARCHAR(5)) || ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
                END IF;
            END IF;
        END IF;
    END IF;

    IF par_udfFilterJson IS NOT NULL THEN
        IF LOWER(var_Query) <> LOWER('') THEN
			raise notice '172%', var_Query;
            var_Query := var_Query || ' INTERSECT ';
        ELSE
            var_Query := '{insertQuery}';
        END IF;
        
        select  coalesce(var_UdfFilterQuery || ' UNION ALL ','') into var_UdfFilterQuery
        			||  filterQuery
        	FROM (
        		select
        		'select
        		distinct User_Id
        		from UDF_Summary
        		where '
        		||
        		case when udf->>'fieldValue' is null
        		then
        			'Field_Value_' ||  cast(udf->>'fieldId' as varchar(10)) || ' is null '
        		else
        			'Field_Value_' || cast(udf->>'fieldId' as varchar(10)) || ' in ( select value from string_split(''' || coalesce(udf->>'fieldValue','null') || ''','','') ' || ')'
        		end
        		as filterQuery from json_array_elements(par_udffilterjson::json) udf
				 where (udf->>'fieldId')::int in ( select Organisation_Meta_Data_Definitions.Field_ID from Organisation_Meta_Data_Definitions)
				
        		);
        		
        	
        		raise notice '200%', var_UdfFilterQuery;

        IF LOWER(COALESCE(var_UdfFilterQuery, '')) <> LOWER('') THEN
            var_UdfFilterQuery := 'select User_Id from
								(
								' || var_UdfFilterQuery || '
								)a group by User_Id having count(1) = ' || CAST (var_udfFilterCount AS VARCHAR(5));
            var_Query := var_Query || var_UdfFilterQuery;
        END IF;
    END IF;

    IF par_userId IS NOT NULL THEN
        IF LOWER(var_Query) <> LOWER('') THEN
            var_Query := var_Query || ' INTERSECT ';
		

        ELSE
            var_Query := '{insertQuery}';
        END IF;
        var_Query := var_Query || 'select ' || CAST (par_userId AS VARCHAR(10)) || ' as User_Id';
    END IF;

    IF par_adminUserId IS NOT NULL AND (par_userId IS NULL OR par_adminUserId <> par_userId) AND (SELECT
        COUNT(user_id)
        FROM public.Get_Allowed_UserIds_For_Admin_Access(par_adminUserId)) > 0 THEN
        IF LOWER(var_Query) <> LOWER('') THEN
            var_Query := var_Query || ' INTERSECT ';
        ELSE
            var_Query := '{insertQuery}';
        END IF;
        var_Query := var_Query || 'SELECT User_Id from Get_Allowed_UserIds_For_Admin_Access(' || CAST (par_adminUserId AS VARCHAR(10)) || ')';
    END IF;

    IF par_firstName IS NOT NULL THEN
        IF LOWER(var_Query) <> LOWER('') THEN
            var_Query := var_Query || ' INTERSECT ';
        ELSE
            var_Query := '{insertQuery}';
        END IF;
        var_Query := var_Query || 'SELECT User_Id from Users where First_Name like ''%' || par_firstName || '%''';
    END IF;

    IF par_lastName IS NOT NULL THEN
        IF LOWER(var_Query) <> LOWER('') THEN
            var_Query := var_Query || ' INTERSECT ';
        ELSE
            var_Query := '{insertQuery}';
        END IF;
        var_Query := var_Query || 'SELECT User_Id from Users where Last_Name like ''%' || par_lastName || '%''';
    END IF;

    IF par_userName IS NOT NULL THEN
        IF LOWER(var_Query) <> LOWER('') THEN
            var_Query := var_Query || ' INTERSECT ';
        ELSE
            var_Query := '{insertQuery}';
        END IF;
        var_Query := var_Query || 'SELECT User_Id from Users where User_Name like ''%' || par_userName || '%''';
    END IF;

    IF (LOWER(par_userIds) <> LOWER('') AND par_userIds IS NOT NULL) THEN
        IF LOWER(var_Query) <> LOWER('') THEN
            var_Query := var_Query || ' INTERSECT ';
        ELSE
            var_Query := '{insertQuery}';
        END IF;
        var_Query := var_Query || 'SELECT value as User_Id from string_split(''' || par_userIds || ''','','')';
    END IF;

    IF par_searchText IS NOT NULL THEN
        IF LOWER(var_Query) <> LOWER('') THEN
            var_Query := var_Query || ' INTERSECT ';
        ELSE
            var_Query := '{insertQuery}';
        END IF;
        var_Query := var_Query || 'SELECT User_Id from Users where ( first_name like ''%' || par_searchText || '%'' 
			or last_name like ''%' || par_searchText || '%'' 
			or user_name like ''%' || par_searchText || '%'' 
			or email like ''%' || par_searchText || '%'' ) ';
    END IF;

    IF par_email IS NOT NULL THEN
        IF LOWER(var_Query) <> LOWER('') THEN
            var_Query := var_Query || ' INTERSECT ';
        ELSE
            var_Query := '{insertQuery}';
        END IF;
        var_Query := var_Query || 'SELECT User_Id from Users where Email like ''%' || par_email || '%''';
    END IF;

    IF par_userContexts IS NOT NULL THEN
        IF LOWER(var_Query) <> LOWER('') THEN
            var_Query := var_Query || ' INTERSECT ';
        ELSE
            var_Query := '{insertQuery}';
        END IF;
        var_Query := var_Query || 'SELECT User_Id from Users where ISJSON(User_Contexts) = 1 
	and  
	exists
	(
		select
		1
		from
		json_array_elements(User_Contexts) as userContext INNER JOIN json_array_elements(' || par_userContexts || ') as filterUserContext  on userContext.value = filterUserContext.value
	)
	';
    END IF;

    IF par_userStatus IS NOT NULL THEN
        IF LOWER(var_Query) <> LOWER('') THEN
            var_Query := var_Query || ' INTERSECT ';
        ELSE
            var_Query := '{insertQuery}';
        END IF;
        var_Query := var_Query || 'SELECT User_Id from Users where User_Status = ' || CAST (par_userStatus AS VARCHAR(1));
    END IF;

    IF par_additionalFilterQuery IS NOT NULL THEN
        IF LOWER(var_Query) <> LOWER('') THEN
            var_Query := var_Query || ' INTERSECT ';
        ELSE
            var_Query := '{insertQuery}';
        END IF;
        var_Query := var_Query || par_additionalFilterQuery;
    END IF;

    IF LOWER(var_Query) <> LOWER('') THEN
        var_Query := regexp_replace(var_Query, '{insertQuery}', 'insert into t$tblfiltereduserids ', 'gi');
		raise notice '%', var_Query;
        execute var_Query;
    ELSE
        INSERT INTO t$tblfiltereduserids
        SELECT
            user_id
            FROM public.users;
    END IF;

    IF par_teamFilterIds IS NOT NULL AND LOWER(par_teamFilterIds) <> LOWER('[]') THEN
        DELETE FROM t$tblfiltereduserids
            WHERE t$tblusergroupsids.userid IS NULL;
    END IF;

    IF par_journeyId IS NOT NULL THEN
        DELETE FROM t$tblfiltereduserids tfu	 
        USING 
         public.journey_users ju, t$tbljourneylaunchdatefilter tjlf
            where tfu.user_id = ju.user_id AND journey_id = par_journeyId        
            and tjlf.learnerlauncheddate = CAST (ju.launched_date AS DATE) AND journey_id = par_journeyId
            and  ju.user_id IS NULL OR (var_isLaunchedDateFilterAvailable <> 0 AND learnerlauncheddate IS NULL);
    END IF;

    IF par_journeyIds IS NOT NULL THEN
        DELETE FROM t$tblfiltereduserids
            WHERE journey_users.user_id IS NULL;
    END IF;

    IF par_moduleId IS NOT NULL AND par_moduleId > 0 THEN
        DELETE FROM t$tblfiltereduserids
            WHERE module_audiences.user_id IS NULL;
    END IF;

    IF (par_moduleId IS NULL OR par_moduleId = 0) AND (par_skillId IS NOT NULL AND par_skillId > 0) THEN
        DELETE FROM t$tblfiltereduserids
            WHERE skill_users_mapping.user_id IS NULL;
    END IF;
    return query
    SELECT
        t$tblfiltereduserids.user_id
        FROM t$tblfiltereduserids
        INNER JOIN public.users
            ON t$tblfiltereduserids.user_id = users.user_id
        WHERE (user_status != 2 OR COALESCE(par_includeInActiveUsers, 0) = 1) AND (users.is_archived IS NULL OR users.is_archived <> true);
   
    DROP TABLE IF EXISTS t$tblfiltereduserids;
   
    
    DROP TABLE IF EXISTS t$tblusergroupsids;
   
    
    DROP TABLE IF EXISTS t$tbljourneylaunchdatefilter;
   
END;
$function$
;