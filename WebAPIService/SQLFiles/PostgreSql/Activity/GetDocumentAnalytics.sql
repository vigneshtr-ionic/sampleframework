DROP TABLE IF EXISTS tblParams;
DROP TABLE IF EXISTS tblResult;

SELECT 
@userId AS userId,
@activityIds AS activityIds
INTO tblParams;

DO $$ 
DECLARE 
    allowed_user_count INT;
    admin_user_id INT;
	activity_ids TEXT;
BEGIN
	SELECT userId, activityIds INTO admin_user_id, activity_ids FROM tblParams LIMIT 1;
	
    CREATE TEMP TABLE tbl_allowed_user_ids (
        user_id INT
    );

    INSERT INTO tbl_allowed_user_ids (user_id)
    SELECT user_id
    FROM get_allowed_userids_for_admin_access(admin_user_id);

    SELECT COUNT(user_id) INTO allowed_user_count FROM tbl_allowed_user_ids;

    IF allowed_user_count = 0 THEN
        INSERT INTO tbl_allowed_user_ids (user_id)
        SELECT user_id
        FROM learner_activity_analytics
        WHERE activity_id = ANY(string_to_array(activity_ids, ',')::INT[]);
    END IF;

	CREATE TEMP TABLE tblResult AS
    SELECT
        laa.user_id AS userId,
        laa.activity_id AS activityId,
        (kv.key)::INT AS pageIndex,
        (kv.value)::INT AS viewedTime,
        (mapping_meta_data->>'contentLanguage') AS contentLanguage
    FROM
        learner_activity_analytics laa
    JOIN
        module_activities_mapping mam ON laa.activity_id = mam.activity_id
    JOIN
        tbl_allowed_user_ids taui ON laa.user_id = taui.user_id
    CROSS JOIN LATERAL
        jsonb_each_text(laa.meta_data) AS kv(key, value)
    WHERE
        laa.activity_id = ANY(string_to_array(activity_ids, ',')::INT[])
        AND laa.meta_data != '{}';
END $$;
SELECT * from tblResult;