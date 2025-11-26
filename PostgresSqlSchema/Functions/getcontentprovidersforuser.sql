CREATE OR REPLACE FUNCTION public.getcontentprovidersforuser(par_userid integer)
 RETURNS TABLE(ruleid text, wherecondition text)
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_UDF_ENTITY_TYPE__CONTENT_PROVIDERS INTEGER DEFAULT 4;
    var_APPLICATION_SETTINGS__CLIENT_ENTITLEMENTS INTEGER DEFAULT 33;
    var_isContentPermissionsEnabled boolean DEFAULT false;
    var_query TEXT;
BEGIN
    SELECT  (Setting_Value::json)->'webEntitlements'->'isContentPermissionsEnabled'  into var_isContentPermissionsEnabled
    	FROM Application_Settings
    	WHERE Setting_Id = var_APPLICATION_SETTINGS__CLIENT_ENTITLEMENTS;
   
    
			raise notice '%', var_isContentPermissionsEnabled;

    IF var_isContentPermissionsEnabled = true THEN
        SELECT
            'select cpp.Mooc_Access->>''providerIds''  as moocPartnerIds, cpp.Artifact_Access->>''types'' as artifactTypes 						 
	FROM 
						(' || STRING_AGG ( 
	'SELECT DISTINCT CASE  WHEN ' || contentpermissionsettings.wherecondition || ' THEN ' ||  contentpermissionsettings.ruleId || '    END AS ruleId     
								FROM 
									UDF_Summary 
								WHERE User_Id = ' || par_userId ,  'UNION' ) ||  ' ) p
						JOIN Content_Provider_Permissions cpp ON p.ruleId = cpp.Rule_Id'
						
            INTO var_query
            FROM (
	SELECT
					rules.ruleId,
					STRING_AGG(udfName || ' IN '||  udfValue, ' AND ') AS whereCondition
				FROM	
				(
					SELECT 
						cpp.Rule_Id as ruleId, 
						'Field_Value_'|| eudfa.Field_Id::text AS udfName, 
						'('|| STRING_AGG(''''||eudfa.List_Item_Id::text|| '''', ',') || ')'  AS udfValue
					FROM 
						Content_Provider_Permissions cpp
					JOIN Entity_User_Defined_Field_Associations eudfa ON eudfa.Context_Id = cpp.Rule_Id
					WHERE 
						eudfa.Context_Type =6
					GROUP BY cpp.Rule_Id, 'Field_Value_'|| eudfa.Field_Id::text
				) rules
				GROUP BY rules.ruleId
	
			) AS contentpermissionsettings;
        var_query := COALESCE(var_query, ' SELECT JSON_QUERY(''["0"]'') as moocPartnerIds, JSON_QUERY(''[]'') as artifactTypes ');
      
		
		return query execute var_query;
    END IF;
END;
$function$
;