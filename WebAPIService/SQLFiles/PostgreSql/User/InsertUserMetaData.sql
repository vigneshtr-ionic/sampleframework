DROP TABLE IF EXISTS tblParams;
DROP TABLE IF EXISTS tblResult;
DROP TABLE IF EXISTS temp_context_info;

CREATE TEMP TABLE temp_context_info (
    context_info BYTEA
);

INSERT INTO temp_context_info (context_info)
VALUES (CAST('ExcludeTrigger' AS BYTEA));

SELECT 
    @fieldId AS fieldId,
    @isSensitive AS isSensitive
INTO tblParams;

DO $$ 
DECLARE 
    is_sensitive BOOLEAN;
    field_id INT;
    context_info BYTEA;
BEGIN
    SELECT isSensitive, fieldId INTO is_sensitive, field_id FROM tblParams LIMIT 1;
    SELECT context_info INTO context_info FROM temp_context_info LIMIT 1;

    IF is_sensitive = TRUE THEN
        INSERT INTO User_Sensitive_Meta_Data(User_Id, Field_Id, Field_Value, Updated_On)
        SELECT 
            User_Id,
            field_id,
            '',
            NOW() AT TIME ZONE 'UTC'
        FROM Users;
    ELSE
        INSERT INTO User_Meta_Data(User_Id, Field_Id, Field_Value, Updated_On)
        SELECT 
            User_Id,
            field_id,
            '',
            NOW() AT TIME ZONE 'UTC'
        FROM Users;
    END IF;
END $$;

DROP TABLE IF EXISTS tblParams;
DROP TABLE IF EXISTS temp_context_info;
