CREATE OR REPLACE FUNCTION public.getinvaliduserswithreasoniniltbatch(par_usernames text, par_adminuserid integer DEFAULT 0, par_emails text DEFAULT NULL::text, par_batchid integer DEFAULT 0, par_moduleid integer DEFAULT 0, par_userids text DEFAULT NULL::text)
 RETURNS TABLE(userid integer, username text, email text, userfullname text, reasoncode integer)
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_multiBatchSupportEnabled BOOLEAN;
    var_allowedUserIdsForAdminAccessCount INTEGER;
    var_moduleType INTEGER;
    
    var_Invalid_User INTEGER DEFAULT 1;
    var_Deactivated_User INTEGER DEFAULT 2;
    var_Locked_User INTEGER DEFAULT 3;
    var_No_Access INTEGER DEFAULT 4;
    var_Restricted_User INTEGER DEFAULT 5;
    var_User_Already_Present_In_The_Batch INTEGER DEFAULT 6;
    var_User_Already_Present_In_The_Module INTEGER DEFAULT 7;
   
BEGIN
    
    var_allowedUserIdsForAdminAccessCount := (SELECT
        COUNT(user_id)
        FROM public.getalloweduseridsforadminaccess(par_adminUserId));
    
    Select (Setting_Value::json->'classroomModuleConfig'->>'multiBatchSupportForLearners')::boolean  into var_multiBatchSupportEnabled 	FROM Application_Settings WHERE Setting_Id = 44;
    
    var_moduleType := (SELECT
        module_type
        FROM public.modules
        WHERE module_id = par_moduleId);
   

    
        
        
    return query
   SELECT 
		U.User_Id as userId,
		 U.user_name  AS userName,
		u.email  AS email,
		U.Display_Name AS userFullName,
		R.ReasonCode AS reasonCode
	FROM Users U
  
	LEFT JOIN Module_Audiences ma on ma.Module_id= par_moduleId  AND ma.User_Id = U.User_Id
	left join lateral
	(
	SELECT
		CASE
			WHEN U.User_Id IS NULL THEN var_Invalid_User
			WHEN U.User_Status = var_Deactivated_User  THEN var_Deactivated_User 
			WHEN U.User_Status=var_Locked_User THEN var_Locked_User   
			WHEN var_moduleType  = 4 AND par_batchId  IN (
				select (ma.Audience_Metadata->>'batchId')::int
				as batchId
				union all
				select 
					(mab->>'batchId')::int as batchId 
	from Module_Audiences ma1 
	cross join lateral 
				 jsonb_array_elements (ma.Audience_Metadata->'additionalBatches') as mab
	where ma.module_id=ma1.module_id
				
			) THEN var_User_Already_Present_In_The_Batch 
			WHEN var_moduleType  = 4 AND var_multiBatchSupportEnabled  = false AND ma.Module_ID IS NOT NULL THEN var_User_Already_Present_In_The_Module 
			WHEN (var_moduleType  = 1 OR var_moduleType  = 2) AND ma.Module_ID IS NOT NULL THEN var_User_Already_Present_In_The_Module
			WHEN U.User_Contexts::text NOT LIKE '%2%' THEN var_No_Access 
			WHEN var_allowedUserIdsForAdminAccessCount > 0 AND (u.User_Id NOT IN (SELECT * FROM dbo.GetAllowedUserIdsForAdminAccess(par_adminUserId))) THEN var_Restricted_User 
			ELSE 0
		END AS ReasonCode
	) R on true
	WHERE R.ReasonCode > 0;
    
    DROP TABLE IF EXISTS t$tbluserdetails;
   
    
    DROP TABLE IF EXISTS t$tbluserids;
   
END;
$function$
;