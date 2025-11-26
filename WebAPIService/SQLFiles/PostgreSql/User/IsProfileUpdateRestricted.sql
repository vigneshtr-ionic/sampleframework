SELECT
    CASE
        WHEN
            COUNT(CASE WHEN Setting_Id IN (3, 4, 5, 6) AND Setting_Value = 'true' THEN 1 END) = 4
            AND 
            COUNT(CASE WHEN Setting_Id = 41 AND jsonb_typeof(Setting_Value::jsonb) = 'object' AND jsonb_extract_path_text(Setting_Value::jsonb, 'disallowUserDefinedFieldsUpdate') = 'true' THEN 1 END) = 1
        THEN TRUE
        ELSE FALSE
    END AS isProfileUpdateRestricted
FROM 
    Application_Settings
WHERE 
    Setting_Id IN (3, 4, 5, 6, 41);