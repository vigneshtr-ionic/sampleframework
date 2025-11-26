CREATE OR REPLACE FUNCTION public.get_content_collection_details(par_contentcollectionids text DEFAULT NULL::text, par_userids text DEFAULT NULL::text)
 RETURNS TABLE(content_collection_id integer, is_collection_published boolean, content_id integer, user_id integer, is_user_completed boolean, last_accessed_on timestamp without time zone, enrolled_on timestamp without time zone, completed_on timestamp without time zone, completion_percentage real, learning_item_type integer, mandatory_item_id integer)
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_contentCollectionIdsCount INTEGER;
    var_userIdsCount INTEGER;
    var_applyContentCollectionIdsFilter BOOLEAN;
    var_applyUserIdsFilter BOOLEAN;
    var_applyINJoin BOOLEAN;
    var_isArtifactEnabled BOOLEAN;
    var_ContentCollectionUsersQuery TEXT DEFAULT '';
    var_ContentCollectionUsersGeneratorQuery TEXT;
    var_query TEXT;
    var_APPLICATION_SETTINGS__CONFIGURATION_FOR_MODULES INT := 44;
    var_JOURNEY_TYPE__CONTENT_COLLECTION INT := 3;
    var_UDF_ENTITY_TYPE__CONTENT_COLLECTION INT := 5;
    var_CONTENT_COLLECTION__AUDIENCE_TYPE__ALL TEXT := '1';
    var_CONTENT_COLLECTION__AUDIENCE_TYPE__SELECTED_UDF TEXT := '2';
    var_JOURNEY_LEARNINGTYPE__MODULE INT := 1;
    var_JOURNEY_LEARNINGTYPE__ARTIFACT INT := 2;
BEGIN
    -- Parsing JSON arrays into temporary tables
    CREATE TEMPORARY TABLE t_tblfiltereduserids (user_id INTEGER);
    CREATE TEMPORARY TABLE t_tblcontentcollectionusers (content_collection_id INTEGER, user_id INTEGER);
    CREATE INDEX ix_t_tblcontentcollectionusers_collectionidx ON t_tblcontentcollectionusers (content_collection_id, user_id);

    -- Insert parsed JSON values into temporary tables
    IF par_userids IS NOT NULL THEN
        INSERT INTO t_tblfiltereduserids (user_id)
        SELECT value::INTEGER FROM json_array_elements_text(par_userids::json);
    END IF;

    IF par_contentcollectionids IS NOT NULL THEN
        INSERT INTO t_tblcontentcollectionusers (content_collection_id)
        SELECT value::INTEGER FROM json_array_elements_text(par_contentcollectionids::json);
    END IF;

    -- Set filter variables
    SELECT COUNT(*) INTO var_contentCollectionIdsCount FROM t_tblcontentcollectionusers;
    SELECT COUNT(*) INTO var_userIdsCount FROM t_tblfiltereduserids;

    var_applyContentCollectionIdsFilter := var_contentCollectionIdsCount > 0;
    var_applyUserIdsFilter := var_userIdsCount > 0;
    var_applyINJoin := var_userIdsCount <= 50;

    -- Assuming the setting for isArtifactEnabled needs to be retrieved and set
    SELECT COALESCE(
        (SELECT TRUE FROM application_settings WHERE setting_id = var_APPLICATION_SETTINGS__CONFIGURATION_FOR_MODULES AND setting_value::jsonb ->> 'artifactModuleConfig.enabled' = 'true'),
        FALSE
    ) INTO var_isArtifactEnabled;

    -- Construct dynamic query for ContentCollectionUsersGeneratorQuery
    var_ContentCollectionUsersGeneratorQuery := '
        SELECT 
            CAST(lj.journey_id AS INTEGER) AS content_collection_id, 
            us.user_id AS user_id
        FROM udf_summary AS us
        ' || CASE WHEN var_applyUserIdsFilter THEN '
            INNER JOIN t_tblfiltereduserids AS tfui
                ON tfui.user_id = us.user_id' ELSE '' END || '
        INNER JOIN learner_journeys lj 
            ON lj.journey_type = ' || var_JOURNEY_TYPE__CONTENT_COLLECTION || '
        ' || CASE WHEN var_applyContentCollectionIdsFilter THEN '
            INNER JOIN t_tblcontentcollectionusers AS cci 
                ON cci.content_collection_id = lj.journey_id
        ' ELSE '' END || '
        LEFT JOIN LATERAL (
            SELECT 
                field_id,
                STRING_AGG(list_item_id::TEXT, '','') AS listItemIds
            FROM entity_user_defined_field_associations
            WHERE context_id = lj.journey_id AND context_type = ' || var_UDF_ENTITY_TYPE__CONTENT_COLLECTION || ' 
            GROUP BY field_id
        ) udf_json ON TRUE
        WHERE lj.journey_metadata IS NOT NULL 
        AND lj.journey_metadata::jsonb ? ''audienceType'' 
        AND lj.journey_metadata::jsonb ->> ''audienceType'' = ''' || var_CONTENT_COLLECTION__AUDIENCE_TYPE__SELECTED_UDF || '''
        GROUP BY lj.journey_id, us.user_id;
    ';

    -- Execute dynamic query
    IF var_ContentCollectionUsersGeneratorQuery IS NOT NULL THEN
        EXECUTE 'INSERT INTO t_tblcontentcollectionusers (content_collection_id, user_id) ' || var_ContentCollectionUsersGeneratorQuery;
    END IF;

    -- Construct main query
var_query := '
    SELECT 
        lj.journey_id AS content_collection_id,
        CASE 
            WHEN lj.journey_metadata::jsonb ? ''isPublished'' AND lj.journey_metadata::jsonb ->> ''isPublished'' = ''true'' THEN TRUE 
            ELSE FALSE 
        END AS is_collection_published,
        COALESCE(m.module_id, a.id) AS content_id,
        COALESCE(ma.user_id, aa.user_id::int) AS user_id,
        COALESCE(ma.is_complete, aa.is_complete, FALSE) AS is_user_completed,
        COALESCE(ma.last_accessed_on, aa.updated_on) AS last_accessed_on,
        CASE 
            WHEN lj.journey_metadata::jsonb ? ''isPublished'' 
                AND lj.journey_metadata::jsonb ->> ''isPublished'' = ''true'' 
                AND COALESCE(ma.published_on, aa.enrolled_on) IS NOT NULL
            THEN 
                CASE 
                    WHEN COALESCE(ma.published_on, aa.enrolled_on) > COALESCE(NULLIF((lj.journey_metadata::jsonb ->> ''publishedOn''), '''')::timestamp, ''1753-01-01''::timestamp)
                    THEN COALESCE(ma.published_on, aa.enrolled_on)
                    ELSE COALESCE(NULLIF((lj.journey_metadata::jsonb ->> ''publishedOn''), '''')::timestamp, ''1753-01-01''::timestamp)
                END
            ELSE NULL
        END AS enrolled_on,
        COALESCE(ma.completed_on, aa.completed_on) AS completed_on,
        COALESCE(ma.completion_percentage, aa.percentage_completion) AS completion_percentage,
        jml.learning_item_type AS learning_item_type,
        jml.mandatory_item_id AS mandatory_item_id
    FROM learner_journeys AS lj
    ' || CASE WHEN var_applyContentCollectionIdsFilter THEN '
        INNER JOIN t_tblcontentcollectionusers AS cci 
            ON cci.content_collection_id = lj.journey_id
    ' ELSE '' END || '
    INNER JOIN journey_mandatory_learning AS jml
        ON lj.journey_id = jml.journey_id
    LEFT JOIN modules AS m
        ON jml.learning_item_type = ' || var_JOURNEY_LEARNINGTYPE__MODULE || '
        AND m.module_id = jml.learning_item_id
    LEFT JOIN module_audiences AS ma 
        ON m.module_id = ma.module_id 
        AND (
            lj.journey_metadata::jsonb ->> ''audienceType'' = ''' || var_CONTENT_COLLECTION__AUDIENCE_TYPE__ALL || '''
            OR ma.user_id IS NULL 
            OR EXISTS (SELECT 1 FROM t_tblcontentcollectionusers WHERE content_collection_id = lj.journey_id AND user_id = ma.user_id)
        )
    ' || CASE WHEN var_applyUserIdsFilter AND var_applyINJoin THEN '
        AND ma.user_id IN (SELECT user_id FROM t_tblfiltereduserids)
    ' ELSE '' END || '
    LEFT JOIN artifacts AS a
        ON jml.learning_item_type = ' || var_JOURNEY_LEARNINGTYPE__ARTIFACT || '
        AND ' || var_isArtifactEnabled || ' = TRUE
        AND a.id = jml.learning_item_id
    LEFT JOIN artifact_audiences AS aa
        ON a.id::text = aa.artifact_id
        AND (
            lj.journey_metadata::jsonb ->> ''audienceType'' = ''' || var_CONTENT_COLLECTION__AUDIENCE_TYPE__ALL || '''
            OR aa.user_id IS NULL 
            OR EXISTS (SELECT 1 FROM t_tblcontentcollectionusers WHERE content_collection_id = lj.journey_id AND user_id = aa.user_id::int)
        )
    ' || CASE WHEN var_applyUserIdsFilter AND var_applyINJoin THEN '
        AND aa.user_id::int IN (SELECT user_id FROM t_tblfiltereduserids)
    ' ELSE '' END || '
    ' || CASE WHEN var_applyUserIdsFilter AND NOT var_applyINJoin THEN '
        INNER JOIN t_tblfiltereduserids AS tfui
            ON tfui.user_id = COALESCE(ma.user_id, aa.user_id::int)
    ' ELSE '' END || '
    WHERE lj.journey_type = ' || var_JOURNEY_TYPE__CONTENT_COLLECTION || ';
';

    -- Execute the main query and return the result
    RETURN QUERY EXECUTE var_query;

    -- Clean up temporary tables
    DROP TABLE IF EXISTS t_tblfiltereduserids;
    DROP TABLE IF EXISTS t_tblcontentcollectionusers;

END;
$function$
;