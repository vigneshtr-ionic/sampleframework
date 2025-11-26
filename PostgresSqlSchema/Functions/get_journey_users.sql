CREATE OR REPLACE FUNCTION public.get_journey_users(par_udffilterjson text, par_journeyid integer DEFAULT NULL::integer, par_offset integer DEFAULT 0, par_fetchcount integer DEFAULT 2000000000, par_adminuserid integer DEFAULT NULL::integer, par_firstname character varying DEFAULT NULL::character varying, par_lastname character varying DEFAULT NULL::character varying, par_username character varying DEFAULT NULL::character varying, par_email character varying DEFAULT NULL::character varying, par_searchtext character varying DEFAULT NULL::character varying, par_includeinactiveusers numeric DEFAULT NULL::numeric, par_journeylaunchdatefilter text DEFAULT NULL::text, par_usernameforencryption character varying DEFAULT NULL::character varying, par_emailforencryption character varying DEFAULT NULL::character varying, par_searchstringforencryption character varying DEFAULT NULL::character varying)
 RETURNS TABLE(dbid integer, userid character varying, userstatus integer, totalcount integer, username character varying)
 LANGUAGE plpgsql
AS $function$
/* -- End of Script 24 */
DECLARE
    var_ColumnEncrytpionEnabled BOOLEAN;
    var_totalCount INTEGER;
    var_Query TEXT;
	var_order_by text;
BEGIN
    /* DROP TABLE IF EXISTS #tblFilteredUserIds */
    CREATE TEMPORARY TABLE t$tblfiltereduserids
    (user_id INTEGER);
   
	SELECT (Setting_Value::json->'piiDataEncyrpted')::boolean into var_ColumnEncrytpionEnabled From Application_Settings Where Setting_Id = 41;
    
    IF var_ColumnEncrytpionEnabled= true THEN
       var_order_by:='totalCount';
        INSERT INTO t$tblfiltereduserids
        SELECT
            *
            FROM filteruseridsforencrypteddb(par_udfFilterJson, NULL, NULL, NULL, NULL, par_adminUserId, par_firstName, par_lastName, par_userNameForEncryption, par_emailForEncryption, NULL, NULL, par_journeyId, par_includeInActiveUsers, par_searchStringForEncryption, NULL, NULL, NULL, par_journeyLaunchDateFilter);
    ELSE
       var_order_by:='userName';
        INSERT INTO t$tblfiltereduserids
        SELECT
            *
            FROM filter_user_ids(par_udfFilterJson, NULL, NULL, NULL, NULL, par_adminUserId, par_firstName, par_lastName, par_userName, par_email, NULL, NULL, par_journeyId, par_includeInActiveUsers, par_searchText, NULL, NULL, NULL, par_journeyLaunchDateFilter);
    END IF;
	
	
	
	
	
    var_totalCount := (SELECT
        COUNT(1)
        FROM t$tblfiltereduserids);
		return query
    select
users.User_id as dbId,
users.User_Name as userId,
users.User_Status as userStatus,
var_totalCount as totalCount,
users.Display_Name as userName
from users inner join t$tblfiltereduserids on users.User_Id = t$tblfiltereduserids.User_Id
ORDER BY 
  var_order_by 
OFFSET par_offset ROWS
FETCH NEXT par_fetchCount ROWS ONLY;
   
   
   
    
    DROP TABLE IF EXISTS t$tblfiltereduserids;
    
END;
$function$
;