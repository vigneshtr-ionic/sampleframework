CREATE OR REPLACE FUNCTION public.get_default_skill_mapping_details(par_skillid integer DEFAULT NULL::integer, par_userid integer DEFAULT NULL::integer, par_offset integer DEFAULT NULL::integer, par_fetchCount integer DEFAULT NULL::integer, par_searchText text DEFAULT NULL::text, par_mappingId integer DEFAULT NULL::integer)
 RETURNS TABLE(mappingid integer, usercount bigint, defaultskillsjson json, qualifyingfieldsjson json)
 LANGUAGE plpgsql
AS $function$

DECLARE
    var_query TEXT DEFAULT '';
    var_fieldIdCount INTEGER;
    var_mappingIdCount INTEGER;
    var_fieldLoopCounter INTEGER DEFAULT 1;
    var_mappingLoopCounter INTEGER DEFAULT 1;
    var_fieldId INTEGER;
    var_userCount INTEGER;
    var_mappingId INTEGER;
	var_udfCriteria JSONB;
    var_userFilterQuery TEXT DEFAULT '';
BEGIN

	DROP TABLE IF EXISTS t$tblmappingdetails;
   
    DROP TABLE IF EXISTS t$tbleligibleuseridsformappingids;

    par_searchtext := REPLACE(par_searchtext, '''', '''''');
      
    CREATE TEMPORARY TABLE t$tblmappingdetails
    (id BIGINT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1),
        mapping_id INTEGER NOT NULL,
        mapping_name VARCHAR(500),
        udf_criteria JSONB);
    CREATE TEMPORARY TABLE t$tbleligibleuseridsformappingids
    (mapping_id INTEGER,
        user_id INTEGER);

    IF par_userId IS NOT NULL THEN
        var_userFilterQuery := '  AND Users.USER_id = ' || CAST (par_userId AS VARCHAR(20));
    END IF;
	
	EXECUTE '
        WITH tblMappingDetails AS (
            SELECT 
                UDFSM.Mapping_Id AS MappingId, 
                UDFSM.Mapping_Name AS MappingName, 
                UDF.udfRestrictions AS UdfCriteria
            FROM
                User_Defined_Fields_Skills_Mapping UDFSM
            LEFT JOIN LATERAL (
                SELECT 
                    JSONB_AGG(
                        JSONB_BUILD_OBJECT(
                            ''fieldId'', UMFVA.Field_Id,
                            ''FieldName'', OMDD.Field_Name,
                            ''listItemId'', UMFVA.List_Item_Id,
                            ''ListItemName'', UDFLM.List_Item_Value
                        ) ORDER BY OMDD.Field_Name ASC, UDFLM.List_Item_Value ASC
                    ) AS udfRestrictions
                FROM 
                    UDFS_Mapping_Field_Value_Associations UMFVA
                    LEFT JOIN Organisation_Meta_Data_Definitions OMDD 
                        ON UMFVA.Field_Id = OMDD.Field_ID
                    LEFT JOIN User_Defined_Fields_List_Master UDFLM 
                        ON UDFLM.List_Item_Id = UMFVA.List_Item_Id 
                        AND UDFLM.Field_Id = UMFVA.Field_Id
                WHERE UMFVA.Mapping_Id = UDFSM.Mapping_Id
            ) AS UDF ON TRUE
            LEFT JOIN LATERAL (
                SELECT 
                    STRING_AGG(CONCAT(FieldName, '': '', ListItemNames), '' '') AS value
                FROM (
                    SELECT 
                        FieldName,
                        STRING_AGG(ListItemName, '', '') AS ListItemNames
                    FROM jsonb_to_recordset(UDF.udfRestrictions) AS A(
                        FieldName VARCHAR(500),
                        ListItemName VARCHAR(500)
                    )
                    GROUP BY FieldName
                ) AS A
            ) AS UdfCriteriaText ON TRUE
            WHERE 
                ($1 IS NULL OR UDFSM.Mapping_Id = $1) AND 
                UdfCriteriaText.value LIKE ''%' || COALESCE(par_searchText, '') || '%''
            ORDER BY UDFSM.Mapping_Id
            OFFSET ' || COALESCE(par_offset, 0) || ' ROWS 
            FETCH NEXT ' || COALESCE(par_fetchCount, 200000000) || ' ROWS ONLY
        )
		INSERT INTO t$tblmappingdetails(mapping_id, mapping_name, udf_criteria)
        SELECT 
            MappingId,
            MappingName,
            UdfCriteria
        FROM tblMappingDetails'
    USING par_mappingId;
		
    var_mappingIdCount := (SELECT
        COUNT(id)
        FROM t$tblmappingdetails);

    WHILE (var_mappingLoopCounter <= var_mappingIdCount) LOOP

		SELECT 
            Mapping_Id, 
            Udf_Criteria
        INTO 
            var_mappingId, 
            var_udfCriteria
        FROM t$tblmappingdetails 
        WHERE Id = var_mappingLoopCounter;

       SELECT INTO var_query '
        SELECT 
            U.User_Id 
        FROM UDF_Summary US
        JOIN Users U ON U.User_Id = US.User_Id
        WHERE
            U.User_Status <> 2 
            AND EXISTS (
                SELECT 1
                FROM jsonb_array_elements(U.User_Contexts::JSONB) AS elem
                WHERE elem::int = 2
            ) ' || var_userFilterQuery || 
            ' AND ' || COALESCE((
                SELECT STRING_AGG(
                    'US.Field_Value_' || "fieldId" || ' IN (' || "listItemIds" || ')', 
                    ' AND '
                )
                FROM (
                    SELECT 
                        "fieldId", 
                        STRING_AGG("listItemId"::TEXT, ',') AS "listItemIds"
                    FROM jsonb_to_recordset('[{"fieldId": 7, "FieldName": "Industry Persona", "listItemId": 17, "ListItemName": "QA Engineer"}]'::JSONB) AS x(
                        "fieldId" INT,
						"FieldName" TEXT,
                        "listItemId" INT,
						"ListItemName" TEXT
                    )
                    GROUP BY "fieldId"
                ) udf
            ), '1 <> 1');

        IF LOWER(var_query) != LOWER('') THEN
            var_query := 'INSERT INTO t$tbleligibleuseridsformappingids select ' || var_mappingId || ',User_Id from  
      (' || var_query || ')a ';
        END IF;
		
		execute var_query;
        
        var_mappingLoopCounter := (var_mappingLoopCounter + 1)::INT;
    END LOOP;
	
    RETURN QUERY 
    select
    Mapping_Id as mappingId,
    (
      select count(distinct User_Id)
      from  t$tbleligibleuseridsformappingids
      where Mapping_Id = udfSkillsMapping.Mapping_Id
    ) as userCount,
    ( select json_agg(temp1) as defaultSkillsJson from 
      (select
      Target_Competency_Level as competencyLevel,
      Is_Mandatory as isMandatory,
      Skills.Skill_Id as skillId,
      skill_Name as name,
      skill_Description as description,
      Skill_Image_Url as imageUrl,
      Programs.Program_Id as programId,
      Program_Name as programName,
      Program_Description as programDescription,
      (
      select count(distinct User_Id) from Skill_Users_Mapping where Skill_Id = Skills.Skill_Id and User_Context_Id  = 2
      and User_Id in
      (
      select User_Id
      from  t$tbleligibleuseridsformappingids
      where Mapping_Id =  udfSkillsMapping.Mapping_Id
      )
      ) as userCount
      from UDFS_Mapping_Skill_Associations
      inner join Skills on UDFS_Mapping_Skill_Associations.Skill_Id = Skills.Skill_Id
      inner join Programs on Skills.Program_Id = Programs.Program_Id
      where Mapping_Id =  udfSkillsMapping.Mapping_Id) as temp1 
     
    ) as defaultSkillsJson,
    (
      select json_agg(temp3) from (select
      Field_Id as fieldId,
      Field_Name as fieldName,
      Field_Type as fieldType,
      null as fieldValue,
      null as fieldCondition,
      Is_Mandatory as isMandatory,
	    (select array_agg(List_Item_Id )
		FROM UDFS_Mapping_Field_Value_Associations
       WHERE Mapping_Id = udfSkillsMapping.Mapping_Id and Field_Id = orgMetaDataDefinitions.Field_ID)::int[] as values,
     
      (
	  select json_agg(temp2) as allowedValues from
      (select
      List_Item_Id as listItemId,
      List_Item_Value as listItemValue,
      List_Item_Condition as listItemCondition,
      false as isAssignedToUsers
      from User_Defined_Fields_List_Master where Field_Id = orgMetaDataDefinitions.Field_Id) as temp2
     
      ) as allowedValues
      from Organisation_Meta_Data_Definitions orgMetaDataDefinitions
      where Field_Id in (select Field_Id from UDFS_Mapping_Field_Value_Associations where Mapping_Id = udfSkillsMapping.Mapping_Id )
      ORDER BY Field_Name
      ) as temp3
    ) as qualifyingFieldsJson
    from t$tblmappingdetails udfSkillsMapping
    where
    (
    	(
    		par_skillid is null
    		or
    		Mapping_Id in
    		(
    			select Mapping_Id from UDFS_Mapping_Skill_Associations where Skill_Id = par_skillid
    		)
    	)  and
    	(
    		(
    			par_userid is null
    			or
    			(
    				select count(distinct User_Id)
    				from  t$tbleligibleuseridsformappingids
    				where Mapping_Id = udfSkillsMapping.Mapping_Id
    			) > 0
    		)
    	)
    );
    
    
    DROP TABLE IF EXISTS t$tblmappingdetails;
    
    DROP TABLE IF EXISTS t$tbleligibleuseridsformappingids;
  
END;
$function$
;