CREATE OR REPLACE FUNCTION public.get_user_details(par_userids text, par_adminuserid integer, par_fetchallowedviews numeric DEFAULT 0, par_userstatus text DEFAULT '[1,2,3,4]'::text, par_includedeleteduser numeric DEFAULT 0, par_includemanagerdetail numeric DEFAULT 1, par_includedates numeric DEFAULT 1, par_includepreferredlanguage numeric DEFAULT 1, par_timezoneoffsetinmins integer DEFAULT 0, par_includeuserid numeric DEFAULT 0, par_includeuserprofilepic numeric DEFAULT 0, INOUT p_refcur refcursor DEFAULT NULL::refcursor)
 RETURNS refcursor
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_UdfHeaderColumnName TEXT DEFAULT NULL;
    var_ManagerHeaderColumnName TEXT DEFAULT NULL; 
    var_ManagerHeaderColumnUserName TEXT DEFAULT NULL;
    var_ManagerColumnName TEXT DEFAULT NULL;
	var_ManagerColumnNameWithType TEXT DEFAULT NULL;
    var_ManagerColumnUserName TEXT DEFAULT NULL;
    var_ManagerTableColumns TEXT DEFAULT NULL;
    var_Query TEXT DEFAULT NULL;
    var_DeletedUsersQuery TEXT DEFAULT NULL;
    var_includeDeactivatedOn NUMERIC(1, 0) DEFAULT NULL;
    var_capturePreferredLanguage VARCHAR(10) DEFAULT NULL;
    var_columnEncryptionEnabled boolean DEFAULT NULL;
    var_allowedUserIdsForAdminAccessCount INTEGER DEFAULT NULL;
	var_user_id_array int[];
BEGIN
    par_timezoneOffsetInMins := (par_timezoneOffsetInMins * - 1)::INT;
	var_user_id_array:= (SELECT (string_to_array(par_userids, ',')::int[]));
    DROP TABLE IF EXISTS t$tblusercontext;
    DROP TABLE IF EXISTS t$tbldeletedusercontext;
    DROP TABLE IF EXISTS t$tblalloweduserids;
    DROP TABLE IF EXISTS t$tbluserstatuslog;
    DROP TABLE IF EXISTS t$tblusermanagersummary;
    DROP TABLE IF EXISTS t$tbluserids;
    DROP TABLE IF EXISTS t$tblusermanagers;
    DROP TABLE IF EXISTS t$tblusersessions;
	DROP TABLE IF EXISTS t$tblusercontext;
   
    
   
    
   
    
 
    
   
  
    
    
    CREATE TEMPORARY TABLE t$tblusercontext
    (user_id INTEGER,
        user_context_names VARCHAR(200));
    CREATE TEMPORARY TABLE t$tblalloweduserids
    (user_id INTEGER);
    CREATE TEMPORARY TABLE t$tbluserstatuslog
    (user_id INTEGER,
        deactivation_on TIMESTAMP WITHOUT TIME ZONE);
    CREATE TEMPORARY TABLE t$tblusermanagersummary
    (user_id INTEGER);
    CREATE TEMPORARY TABLE t$tbluserids
    (user_id INTEGER);
    CREATE INDEX ix_t$tbluserids_clindx_tbluserids ON t$tbluserids
        (user_id);
    CREATE TEMPORARY TABLE t$tblusermanagers
    (user_id INTEGER,
        manager_id INTEGER,
        manager_type_id INTEGER,
        updated_on TIMESTAMP WITHOUT TIME ZONE);
    CREATE TEMPORARY TABLE t$tblusersessions
    (user_id INTEGER,
        login_time VARCHAR(50));
   
    SELECT (Setting_Value::json->>'piiDataEncyrpted')::boolean into var_columnEncryptionEnabled
                                        FROM   Application_Settings
                                        WHERE  Setting_Id = 41;
    
    IF par_fetchAllowedViews = 1 THEN
    insert into t$tblusercontext
	select  user_id,
	string_agg( v.User_Context_Terminology_Name || 'View',',' )
	
	from users cross join   jsonb_array_elements(User_Contexts)  as f
		join UserContext_View v on v.User_Context_Id= f.value::int 
	where (
		CASE
        WHEN par_userIds IS NOT NULL THEN User_Id = any(var_user_id_array)
        ELSE TRUE end 
    ) group by 	users.user_id;
       
    END IF;

    IF par_includeDeletedUser = 1 THEN
  
	INSERT INTO t$tbluserids
	SELECT User_Id FROM Users 
	where (
		CASE
        WHEN par_userIds IS NOT NULL THEN User_Id = any(var_user_id_array)
        ELSE TRUE
    END	
	)	
	UNION 
	SELECT User_Id FROM Users_Deleted
	where (
		CASE
        WHEN par_userIds IS NOT NULL THEN User_Id = any(var_user_id_array)
        ELSE TRUE
    END	
	);
       
	INSERT INTO t$tblusermanagers
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers 
	where (
		CASE
        WHEN par_userIds IS NOT NULL THEN User_Id = any(var_user_id_array)
        ELSE TRUE
    END	
	)
	UNION 
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers_Deleted
	where (
		CASE
        WHEN par_userIds IS NOT NULL THEN User_Id = any(var_user_id_array)
        ELSE TRUE
    END	
	);
      
     
	INSERT INTO t$tblusersessions
	SELECT User_Id, CAST(MAX(Login_Time) AS TIMESTAMP) AS Login_Time FROM User_Sessions 
	where (
		CASE
        WHEN par_userIds IS NOT NULL THEN User_Id = any(var_user_id_array)
        ELSE TRUE
    END	
	)
	GROUP BY User_Id 
	UNION
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions_DELETED 
	where (
		CASE
        WHEN par_userIds IS NOT NULL THEN User_Id = any(var_user_id_array)
        ELSE TRUE
    END	
	)
	GROUP BY User_Id;
	
     
    ELSE
  
	INSERT INTO t$tbluserids
	SELECT User_Id FROM Users
	where (
		CASE
        WHEN par_userIds IS NOT NULL THEN User_Id = any(var_user_id_array)
        ELSE TRUE
    END	
	);
       
	INSERT INTO t$tblusersessions
	SELECT User_Id, CAST(MAX(Login_Time) AS TIMESTAMP) AS Login_Time FROM User_Sessions 
	where (
		CASE
        WHEN par_userIds IS NOT NULL THEN User_Id = any(var_user_id_array)
        ELSE TRUE
    END	
	)
	GROUP BY User_Id;
	
    END IF;

   SELECT (Setting_Value::json->'clientDefaults->>apturePreferredLanguage') into var_capturePreferredLanguage
                                         FROM   Application_settings
                                         WHERE  Setting_Id = 42;
    
    SELECT
       string_agg( udfheadercolumnname,',')
        INTO var_UdfHeaderColumnName
        FROM (SELECT
            field_id,
            CASE
                WHEN LOWER(field_type) = LOWER('String') THEN 'Field_Value_' || CAST (field_id AS VARCHAR(10))
                ELSE 'List_Item_Value_' || CAST (field_id AS VARCHAR(10))
            END || ' as "' || field_name || '"' AS udfheadercolumnname
            FROM public.organisation_meta_data_definitions) AS columnnames;

    IF (par_includeManagerDetail = 1) THEN
        SELECT
            string_agg( managerheadercolumnname,',')
           INTO var_ManagerHeaderColumnName
            FROM (SELECT
                '(select Display_Name from Users where User_Id = t$tblusermanagersummary."' || manager_type_name || ' User_Id") as "' || manager_type_name || ' (Manager Type)"' AS managerheadercolumnname
                FROM public.manager_type_definitions) AS columnnames;
        SELECT
           string_agg( managercolumnusername,',')
            INTO var_ManagerHeaderColumnUserName
            FROM (SELECT
                '(select User_Name from Users where User_Id = t$tblusermanagersummary."' ||  manager_type_name || ' User_Id") as "' || manager_type_name || ' User Id (Manager Type)"' AS managercolumnusername
                FROM public.manager_type_definitions) AS columnnames;
        SELECT
            'user_id int,'  || STRING_AGG(col1, ',') INTO var_ManagerColumnName
            FROM (SELECT
                QUOTE_IDENT(manager_type_name) || ' ' AS col1 
             
                FROM (SELECT DISTINCT
                    manager_type_name AS manager_type_name, manager_type_id
                    FROM public.manager_type_definitions) AS columnnames) AS subq;
		SELECT
            'user_id int,'  || STRING_AGG(col1, ',') INTO var_ManagerColumnNameWithType
            FROM (SELECT
                QUOTE_IDENT(manager_type_name) || ' int' AS col1 
             
                FROM (SELECT DISTINCT
                    manager_type_name AS manager_type_name, manager_type_id
                    FROM public.manager_type_definitions) AS columnnames) AS subq;
        SELECT
            COALESCE(var_ManagerColumnUserName || ', ', '') || QUOTE_IDENT(manager_type_name)
            INTO var_ManagerColumnUserName
            FROM (SELECT DISTINCT
                CONCAT(manager_type_name, ' ', 'User Id') AS manager_type_name, manager_type_id
                FROM public.manager_type_definitions) AS columnuserids;
        SELECT
             string_agg(columnname, ', ADD COLUMN ') 
            INTO var_ManagerTableColumns
            FROM (SELECT DISTINCT
                QUOTE_IDENT(manager_type_name || ' User_Id') || ' int' AS columnname, manager_type_id
                FROM public.manager_type_definitions) AS columnnames;
       execute 'ALTER TABLE t$tblusermanagersummary ADD COLUMN' || var_ManagerTableColumns;
       
 


	execute  'insert into t$tblusermanagersummary
	select * from crosstab(''
		Select *  from
		
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select  User_Id from Users
				where User_Id = User_Managers.Manager_Id limit 1
			) as Manager_Name
			from t$tbluserids
			inner join Users on t$tbluserids.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) ''	) as ct ( ' || var_ManagerColumnNameWithType || ' )'; 
		
		
        IF par_includeDeletedUser = 1 THEN
       
	execute  'insert into t$tblusermanagersummary
	select * from crosstab(''			
			Select * from
			(select * from
			(
				select 
				Users_Deleted.User_Id,
				Manager_Type_Name as Manager_Type_Name,		
				(
					select  User_Id from Users
					where User_Id = t$tblusermanagers.Manager_Id limit 1
				) as Manager_Name
				from t$tbluserids
				inner join Users_Deleted on t$tbluserids.User_Id = Users_Deleted.User_Id 
				left join t$tblusermanagers on Users_Deleted.User_Id = t$tblusermanagers.User_Id
				left join Manager_Type_Definitions on t$tblusermanagers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) ''	) as ct ( ' || var_ManagerColumnNameWithType || ' )'; 
            
        END IF;
    END IF;
    var_allowedUserIdsForAdminAccessCount := (SELECT
        COUNT(user_id)
        FROM public.get_allowed_userids_for_admin_access(par_adminUserId));

    IF var_allowedUserIdsForAdminAccessCount > 0 THEN
        INSERT INTO t$tblalloweduserids
        SELECT
            user_id
            FROM public.get_allowed_userids_for_admin_access(par_adminUserId);

        IF NOT EXISTS (SELECT
            user_id
            FROM t$tblalloweduserids
            WHERE user_id = par_adminUserId) THEN
            INSERT INTO t$tblalloweduserids (user_id)
            VALUES (par_adminUserId);
        END IF;
    END IF;
   
    IF EXISTS (SELECT value::int
                   FROM   json_array_elements_text(par_userstatus::json)
                   WHERE  value::int IN (2, 3))
            then
             
    	insert into t$tbluserstatuslog
    	select User_Id,max(Changed_On) from users_status_log
    	where New_User_Status in (2,3)
    	and  (
		CASE
        WHEN par_userIds IS NOT NULL THEN User_Id = any(var_user_id_array)
        ELSE TRUE
    END	
	)    	group by User_Id;
    	
          
                 var_includeDeactivatedOn := 1;
            END if;

    IF par_includeDeletedUser = 1 THEN
        var_includeDeactivatedOn := 1;
        CREATE TEMPORARY TABLE t$tbldeletedusercontext
        (user_id INTEGER,
            user_context_names VARCHAR(200));
        IF par_fetchAllowedViews = 1 THEN
		insert into t$tbldeletedusercontext
	select  Users_Deleted.user_id,
	string_agg( v.User_Context_Terminology_Name || 'View',',' )
	
	from Users_Deleted cross join   jsonb_array_elements(User_Contexts)  as f
		join UserContext_View v on v.User_Context_Id= f.value::int 
	where (
		CASE
        WHEN par_userIds IS NOT NULL THEN User_Id = any(var_user_id_array)
        ELSE TRUE
    END	
	)
	GROUP BY users.User_Id;

        END IF;

        var_DeletedUsersQuery := '
	select 
    ' ||
        CASE par_includeUserId = 1
            WHEN TRUE THEN 'Users_Deleted.User_Id as Id,'
            ELSE ''
        END || '
	' ||
        CASE par_includeUserProfilePic = 1
            WHEN TRUE THEN 'Users_Deleted.Profile_Pic as profilePic,'
            ELSE ''
        END || '
	Display_Name as "User Name",
	First_Name as "First Name",
	Last_Name as "Last Name",
	Users_Deleted.User_Name as "User Id",
	Email as "User Email",
	Mobile_Number as "Mobile Number",
	''Deleted'' as Status,
	' ||
        CASE par_includeDates = 1
            WHEN TRUE THEN 'Created_On as Created_On, 
		Updated_On as "Last Modified Date",
	Login_Time as "Last Login Date",'
            ELSE ''
        END || '
	' ||
        CASE LOWER(var_capturePreferredLanguage) = LOWER('true') AND par_includePreferredLanguage = 1
            WHEN TRUE THEN 'case when User_Preferred_Language is null then ''English'' else Language_Name end as User Preferred Language,'
            ELSE ''
        END || '
	' ||
        CASE par_includeDates = 1
            WHEN TRUE THEN 'Updated_On as "Deleted On / Deactivated on",'
            ELSE ''
        END || '
	' ||
        CASE par_fetchAllowedViews = 1
            WHEN TRUE THEN 'User_Context_Names as Allowed Views,'
            ELSE ''
        END || '
	' ||
        CASE LOWER(var_ManagerHeaderColumnName) <> LOWER('')
            WHEN TRUE THEN var_ManagerHeaderColumnName || ','
            ELSE ''
        END || '
	' ||
        CASE LOWER(var_ManagerHeaderColumnUserName) <> LOWER('')
            WHEN TRUE THEN var_ManagerHeaderColumnUserName || ','
            ELSE ''
        END || '
	' || var_UdfHeaderColumnName || '
	from Users_Deleted
	' ||
        CASE par_fetchAllowedViews = 1
            WHEN TRUE THEN 'inner join t$tbldeletedusercontext on Users_Deleted.User_Id = t$tbldeletedusercontext.User_Id'
            ELSE ''
        END || '
	' ||
        CASE par_includeManagerDetail = 1
            WHEN TRUE THEN ' left join t$tblusermanagersummary on Users_Deleted.User_Id = t$tblusermanagersummary.User_Id '
            ELSE ''
        END || 'left join UDF_Summary on Users_Deleted.User_Id = UDF_Summary.User_Id
	left join t$tblusersessions on Users_Deleted.User_Id = t$tblusersessions.User_Id
	left join Constants_Language on Users_Deleted.User_Preferred_language = Constants_Language.Disprz_Language_code
	where Users_Deleted.User_Id in (' || COALESCE(par_userIds, 'Users_Deleted.User_Id') || ') and 
	(
		' || CAST (var_allowedUserIdsForAdminAccessCount AS VARCHAR(20)) || ' = 0
		OR
		Users_Deleted.User_Id IN (SELECT User_Id from  t$tblalloweduserids)
	) ';
	raise notice 'var_DeletedUsersQuery %',var_DeletedUsersQuery;
    END IF;
  raise notice 'end of 410';

    IF par_userStatus IS NOT NULL THEN
        var_Query := '
	select
	' ||
        CASE par_includeUserId = 1
            WHEN TRUE THEN 'Users.User_Id as Id,'
            ELSE ''
        END || '
	' ||
        CASE par_includeUserProfilePic = 1
            WHEN TRUE THEN 'Users.Profile_Pic as profilePic,'
            ELSE ''
        END || '
	Users.Display_Name as "User Name",
	Users.First_Name as "First Name",
	Users.Last_Name as "Last Name",
	Users.User_Name as "User Id",
	Users.Email as "User Email",
	Users.Mobile_Number as "Mobile Number",
	case when Users.User_Status = 1 then ''Active'' when Users.User_Status = 2 then ''Inactive'' when Users.User_Status = 3 then ''Locked'' when Users.User_Status = 4 then ''Guest'' else ''Active'' end as Status,
	' ||
        CASE par_includeDates = 1
            WHEN TRUE THEN 'Users.Created_On as  "Created On",
	Users.Updated_On as "Last Modified Date",
	Login_Time as "Last Login Date",'
            ELSE ''
        END || '
	' ||
        CASE LOWER(var_capturePreferredLanguage) = LOWER('true') AND par_includePreferredLanguage = 1
            WHEN TRUE THEN 'case when Users.User_Preferred_Language is null then ''English'' else Language_Name end as User Preferred Language,'
            ELSE ''
        END || '
	' ||
        CASE var_includeDeactivatedOn = 1 AND par_includeDates = 1
            WHEN TRUE THEN 'case when Users.User_Status = 1 OR Users.User_Status = 4 then null when Users.User_Status = 2 OR Users.User_Status = 3 then 
			 COALESCE(Deactivation_on,Users.Updated_on) else null end   as " Deleted On / Deactivated on" , '
            ELSE ''
        END || '
	' ||
        CASE par_fetchAllowedViews = 1
            WHEN TRUE THEN 'User_Context_Names as Allowed Views,'
            ELSE ''
        END || '
	' ||
        CASE LOWER(var_ManagerHeaderColumnName) <> LOWER('')
            WHEN TRUE THEN var_ManagerHeaderColumnName || ','
            ELSE ''
        END || '
	' ||
        CASE LOWER(var_ManagerHeaderColumnUserName) <> LOWER('')
            WHEN TRUE THEN var_ManagerHeaderColumnUserName || ','
            ELSE ''
        END || '
	' || var_UdfHeaderColumnName || '
	from Users
	' ||
        CASE par_fetchAllowedViews = 1
            WHEN TRUE THEN 'inner join t$tblusercontext on Users.User_Id = t$tblusercontext.User_Id'
            ELSE ''
        END || '
	left join t$tblusermanagersummary on Users.User_Id = t$tblusermanagersummary.User_Id
	left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	left join t$tblusersessions on Users.User_Id = t$tblusersessions.User_Id
	left join Constants_Language on Users.User_Preferred_language = Constants_Language.Disprz_Language_code
	left join t$tbluserstatuslog on  Users.User_Id = t$tbluserstatuslog.User_Id
	where Users.User_Id in (' || COALESCE(par_userIds, 'Users.User_Id') || ') and
	(
	' || CAST (var_allowedUserIdsForAdminAccessCount AS VARCHAR(20)) || ' = 0
	OR
	Users.User_Id IN (SELECT User_Id from  t$tblalloweduserids)
	) AND Users.User_Status in ( select value::int from json_array_elements_text(''' || par_userStatus || '''))
	' ||
        CASE par_includeDeletedUser = 1
            WHEN TRUE THEN 'union ' || var_DeletedUsersQuery || ''
            ELSE ''
        END || '
	order by ' ||
        CASE var_columnEncryptionEnabled = true
            WHEN TRUE THEN 'CAST(SWITCHOFFSET(Users.Created_On,' || CAST (COALESCE(par_timezoneOffsetInMins, '330') AS VARCHAR(5)) || ') AS DATETIME)'
            ELSE 'Users.Display_Name '
        END;
       raise notice 'executing  %', var_Query;
	 open p_refcur for 
        EXECUTE var_Query;
        
    ELSE
        IF par_includeDeletedUser = 1 THEN
            var_DeletedUsersQuery := var_DeletedUsersQuery || ' order by ' ||
            CASE var_columnEncryptionEnabled = 1
                WHEN TRUE THEN 'CAST(SWITCHOFFSET(Users_DELETED.Created_On,' || CAST (COALESCE(par_timezoneOffsetInMins, '330') AS VARCHAR(5)) || ') AS DATETIME)'
                ELSE 'Users_Deleted.Display_Name '
            END;
			       raise notice 'executing deleted  %', var_DeletedUsersQuery;

open p_refcur for 
            execute var_DeletedUsersQuery;
        END IF;
    END IF;
    
    
    
  
END;
$function$
;