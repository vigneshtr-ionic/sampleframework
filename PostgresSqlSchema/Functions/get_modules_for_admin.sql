CREATE OR REPLACE FUNCTION get_modules_for_admin(
    par_search_text TEXT DEFAULT NULL,
    par_offset INT DEFAULT 0,
    par_fetch_count INT DEFAULT 20,
    par_version_locale_text TEXT DEFAULT 'Version',
    par_activity_type INT DEFAULT NULL
)
RETURNS TABLE (
    moduleid INT,
    modulename VARCHAR,
    skillname VARCHAR
) AS
$$
DECLARE
    var_sql TEXT;
    sanitized_search_text TEXT;
BEGIN
    sanitized_search_text := REPLACE(par_search_text, '''', '''''');

    var_sql := '
    SELECT 
        m.module_id AS moduleid,
        CASE 
            WHEN COALESCE((m.module_metadata->>''versionSetting'')::jsonb->>''isVersionEnabled'', ''false'') = ''true'' 
            THEN m.module_name || '' ( '' || ' || quote_literal(par_version_locale_text) || ' || m.version_name || '' )'' 
            ELSE m.module_name 
        END AS modulename,
        s.skill_name AS skillname
    FROM modules m
    JOIN skills s ON m.skill_id = s.skill_id
    ';

    IF par_activity_type IS NOT NULL THEN
        var_sql := var_sql || '
        INNER JOIN module_activities_mapping mam ON m.module_id = mam.module_id
        INNER JOIN activities a ON mam.activity_id = a.activity_id ';
    END IF;

    var_sql := var_sql || '
    WHERE (COALESCE(' || quote_literal(sanitized_search_text) || ', '''') = '''' 
           OR m.module_name LIKE ' || quote_literal(sanitized_search_text || '%') || ' COLLATE "C") 
      AND m.module_metadata IS NOT NULL ';

    IF par_activity_type IS NOT NULL THEN
        var_sql := var_sql || ' AND a.activity_type_id = ' || par_activity_type || ' 
        GROUP BY m.module_id, m.module_name, m.module_metadata, m.version_name, s.skill_name ';
    END IF;

    var_sql := var_sql || '
    ORDER BY m.module_name
    OFFSET ' || par_offset || ' LIMIT ' || par_fetch_count;

    RETURN QUERY EXECUTE var_sql;
END;
$$
LANGUAGE plpgsql;