DROP FUNCTION IF EXISTS public.get_userdetails_for_input;
CREATE OR REPLACE FUNCTION public.get_userdetails_for_input(par_userids text, 
    par_adminuserid integer, 
    par_excludeduserstatus character varying DEFAULT '[2]'::character varying,
    par_filteredUdf character varying DEFAULT null::character varying)
 RETURNS refcursor
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_udfSummaryColumnWithAlias TEXT;
    var_query TEXT;
    var_allowedUserIdsForAdminAccessCount INTEGER;
	ref_cursor REFCURSOR := 'mycursor';
BEGIN

	DROP TABLE IF EXISTS t$tbluserstatus;
    
    
    DROP TABLE IF EXISTS t$tbluserdetails;
    
    DROP TABLE IF EXISTS t$tbluserlist;
	
    CREATE TEMPORARY TABLE t$tbluserstatus
    (userstatus INTEGER);
    
    insert into t$tbluserstatus    
	SELECT    
     json_array_elements_text(par_excludeduserstatus::json)::int;
      
    
    
    CREATE TEMPORARY TABLE t$tbluserdetails
    (userid INTEGER);
    INSERT INTO t$tbluserdetails
    SELECT
        value
        FROM string_split(par_userIds, ',');
	  
    CREATE TEMPORARY TABLE t$tbluserlist
    (user_id INTEGER);
    var_allowedUserIdsForAdminAccessCount := (SELECT
        COUNT(user_id)
        FROM public.get_allowed_userids_for_admin_access(par_adminUserId));
SELECT
    string_agg(columnname, ',') AS columnname
INTO var_udfSummaryColumnWithAlias
FROM (
    SELECT
        field_id,
        CASE
            WHEN field_type = 'string' THEN 'Field_Value_' || CAST(field_id AS VARCHAR(10))
            ELSE 'List_Item_Value_' || CAST(field_id AS VARCHAR(10))
        END || ' AS "' || replace(field_name COLLATE "C", ' ', '_') || '"' AS columnname
    FROM public.organisation_meta_data_definitions omdd
    LEFT JOIN 
        jsonb_array_elements_text(par_filteredUdf::jsonb) u(value) ON u.value::text = omdd.field_id::text
    WHERE 
        (par_filteredUdf IS NULL OR u.value IS NOT NULL)
        AND (jsonb_typeof(par_filteredUdf::jsonb) = 'array' OR par_filteredUdf IS NULL)
) AS columnnames;
RAISE NOTICE '%', var_udfSummaryColumnWithAlias;

    INSERT INTO t$tbluserlist
    SELECT DISTINCT
        u.user_id
        FROM public.users AS u
        JOIN t$tbluserdetails
            ON user_id = t$tbluserdetails.userid
        LEFT OUTER JOIN t$tbluserstatus AS us
            ON u.user_status = us.userstatus
        WHERE us.userstatus IS NULL AND STRPOS(user_contexts::text, '2') > 0 AND (var_allowedUserIdsForAdminAccessCount = 0 OR u.user_id IN (SELECT
            user_id
            FROM public.get_allowed_userids_for_admin_access(par_adminUserId)));
	
	
var_query := 'SELECT t$tbluserlist.user_id AS "userId", 
                      Users.user_name AS "userName", 
                      Users.display_name AS "userFullName", 
                      Users.email AS "email",
                      Users.User_Status AS "userStatus"
                      ' || CASE WHEN COALESCE(var_udfSummaryColumnWithAlias, '') <> '' 
                            THEN ', ' || var_udfSummaryColumnWithAlias
                            ELSE ''
                        END || '
              FROM t$tbluserlist 
              INNER JOIN Users ON Users.user_id = t$tbluserlist.user_id 
              LEFT JOIN UDF_Summary ON t$tbluserlist.user_id = UDF_Summary.user_id';
	raise notice '%', var_query;
	 OPEN ref_cursor FOR  execute var_query ;
	
     RETURN (ref_cursor);  
END;
$function$
;