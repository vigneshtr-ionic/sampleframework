CREATE OR REPLACE FUNCTION public.get_content_providers_for_user(par_userid integer, INOUT p_refcur refcursor DEFAULT NULL::refcursor, INOUT p_refcur1 refcursor DEFAULT NULL::refcursor)
 RETURNS record
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_UDF_ENTITY_TYPE__CONTENT_PROVIDERS INTEGER DEFAULT 4;
    var_APPLICATION_SETTINGS__CLIENT_ENTITLEMENTS INTEGER DEFAULT 33;
    var_isContentPermissionsEnabled boolean DEFAULT false;
    var_query TEXT;
BEGIN
    SELECT (Setting_Value::json)->'webEntitlements'->>'isContentPermissionsEnabled' INTO var_isContentPermissionsEnabled
    FROM Application_Settings
    WHERE Setting_Id = var_APPLICATION_SETTINGS__CLIENT_ENTITLEMENTS;
   
    OPEN p_refcur FOR
    SELECT var_isContentPermissionsEnabled;
    RAISE NOTICE '%', var_isContentPermissionsEnabled;

    IF var_isContentPermissionsEnabled THEN
        SELECT 'SELECT cpp.Mooc_Access->>''providerIds'' AS moocPartnerIds, cpp.Artifact_Access->>''types'' AS artifactTypes 
                FROM (' || STRING_AGG('SELECT DISTINCT CASE WHEN ' || contentpermissionsettings.wherecondition || ' THEN ' || contentpermissionsettings.ruleId || ' END AS ruleId 
                                      FROM UDF_Summary 
                                      WHERE User_Id = ' || par_userid, ' UNION ') || ') p
                JOIN Content_Provider_Permissions cpp ON p.ruleId = cpp.Rule_Id'
        INTO var_query
        FROM (
            SELECT
                rules.ruleId,
                STRING_AGG(udfName || ' IN '|| udfValue, ' AND ') AS whereCondition
            FROM (
                SELECT 
                    cpp.Rule_Id AS ruleId, 
                    'Field_Value_'|| eudfa.Field_Id::text AS udfName, 
                    '(' || STRING_AGG('''' || eudfa.List_Item_Id::text || '''', ',') || ')' AS udfValue
                FROM 
                    Content_Provider_Permissions cpp
                JOIN Entity_User_Defined_Field_Associations eudfa ON eudfa.Context_Id = cpp.Rule_Id
                WHERE 
                    eudfa.Context_Type = 6
                GROUP BY cpp.Rule_Id, eudfa.Field_Id
            ) rules
            GROUP BY rules.ruleId
        ) AS contentpermissionsettings;
        
        RAISE NOTICE '%', var_query;
        var_query := COALESCE(var_query, 'SELECT ''[0]''::text AS moocPartnerIds, ''[]''::text AS artifactTypes');
      
        OPEN p_refcur1 FOR EXECUTE var_query;
    ELSE
        OPEN p_refcur1 FOR
        SELECT '[]'::text AS moocPartnerIds, '[]'::text AS artifactTypes;
    END IF;
END;
$function$
;