SELECT
    CASE
        WHEN COUNT(CASE WHEN Setting_Id IN (3, 5) AND Setting_Value = 'true' THEN 1 END) = 2 THEN TRUE
        ELSE FALSE
    END AS IsPasswordUpdateRestricted,
    CASE
        WHEN COUNT(CASE WHEN Setting_Id IN (4, 6) AND Setting_Value = 'true' THEN 1 END) = 2
             AND COUNT(CASE WHEN Setting_Id = 41 AND jsonb_typeof(Setting_Value::jsonb) = 'object' AND jsonb_extract_path_text(Setting_Value::jsonb, 'disallowUserFirstClassFieldsUpdate') = 'true' THEN 1 END) = 1 THEN TRUE
        ELSE FALSE
    END AS IsBasicProfileUpdateRestricted,
    CASE
        WHEN COUNT(CASE WHEN Setting_Id = 41 AND jsonb_typeof(Setting_Value::jsonb) = 'object' AND jsonb_extract_path_text(Setting_Value::jsonb, 'disallowUserDefinedFieldsUpdate') = 'true' THEN 1 END) = 1 THEN TRUE
        ELSE FALSE
    END AS IsUdfUpdateRestricted
FROM
    application_settings
WHERE
    Setting_Id IN (3, 4, 5, 6, 41);