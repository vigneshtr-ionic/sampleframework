WITH moduleAudienceMapping AS (
    SELECT 
        umd.field_id,
        omdd.field_name,
        COALESCE(CASE 
                    WHEN omdd.field_type = 'String' THEN umd.field_value 
                    ELSE udf.list_item_value 
                 END, '') AS field_value,
        COUNT(DISTINCT umd.user_id) AS user_count
    FROM 
        organisation_meta_data_definitions omdd
    INNER JOIN 
        user_meta_data umd ON omdd.field_id = umd.field_id
    LEFT JOIN 
        user_defined_fields_list_master udf ON umd.field_id = udf.field_id 
                                            AND umd.field_value = CAST(udf.list_item_id AS VARCHAR)
    INNER JOIN 
        module_audiences ma ON umd.user_id = ma.user_id
    WHERE 
        umd.field_id = @fieldId 
        AND ma.module_id = (SELECT module_id FROM module_activities_mapping WHERE activity_id = @activityId)
    GROUP BY 
        umd.field_id,
        omdd.field_name,
        CASE 
            WHEN omdd.field_type = 'String' THEN umd.field_value 
            ELSE udf.list_item_value 
        END
), learnerActivityAnalyticsmapping AS (
    SELECT 
        umd.field_id,
        omdd.field_name,
        COALESCE(CASE 
                    WHEN omdd.field_type = 'String' THEN umd.field_value 
                    ELSE udf.list_item_value 
                 END, '') AS field_value,
        COUNT(DISTINCT umd.user_id) AS user_count
    FROM 
        organisation_meta_data_definitions omdd
    INNER JOIN 
        user_meta_data umd ON omdd.field_id = umd.field_id
    LEFT JOIN 
        user_defined_fields_list_master udf ON umd.field_id = udf.field_id 
                                            AND umd.field_value = CAST(udf.list_item_id AS VARCHAR)
    INNER JOIN 
        learner_activity_analytics laa ON umd.user_id = laa.user_id
    WHERE 
        umd.field_id = @fieldId 
        AND laa.activity_id = @activityId
    GROUP BY 
        umd.field_id,
        omdd.field_name,
        CASE 
            WHEN omdd.field_type = 'String' THEN umd.field_value 
            ELSE udf.list_item_value 
        END
), learnerActivityCompletionMapping AS (
    SELECT 
        umd.field_id,
        omdd.field_name,
        COALESCE(CASE 
                    WHEN omdd.field_type = 'String' THEN umd.field_value 
                    ELSE udf.list_item_value 
                 END, '') AS field_value,
        COUNT(DISTINCT umd.user_id) AS user_count
    FROM 
        organisation_meta_data_definitions omdd
    INNER JOIN 
        user_meta_data umd ON omdd.field_id = umd.field_id
    LEFT JOIN 
        user_defined_fields_list_master udf ON umd.field_id = udf.field_id 
                                            AND umd.field_value = CAST(udf.list_item_id AS VARCHAR)
    INNER JOIN 
        learner_activity_completion lac ON umd.user_id = lac.user_id
    WHERE 
        umd.field_id = @fieldId 
        AND lac.activity_id = @activityId 
        AND lac.completion_metadata IS NOT NULL 
        AND (CAST((lac.completion_metadata->>'total_correct') AS DECIMAL) / @questionCount * 100) >= @percentageRequired
    GROUP BY 
        umd.field_id,
        omdd.field_name,
        CASE 
            WHEN omdd.field_type = 'String' THEN umd.field_value 
            ELSE udf.list_item_value 
        END
), averageTimeSpentMapping AS (
    SELECT 
        umd.field_id,
        omdd.field_name,
        COALESCE(CASE 
                    WHEN omdd.field_type = 'String' THEN umd.field_value 
                    ELSE udf.list_item_value 
                 END, '') AS field_value,
        AVG((lac.completion_metadata->>'time')::INT) AS average_time
    FROM 
        organisation_meta_data_definitions omdd
    INNER JOIN 
        user_meta_data umd ON omdd.field_id = umd.field_id
    LEFT JOIN 
        user_defined_fields_list_master udf ON umd.field_id = udf.field_id 
                                            AND umd.field_value = CAST(udf.list_item_id AS VARCHAR)
    INNER JOIN 
        learner_activity_completion lac ON umd.user_id = lac.user_id
    WHERE 
        umd.field_id = @fieldId 
        AND lac.activity_id = @activityId 
        AND lac.completion_metadata IS NOT NULL
    GROUP BY 
        umd.field_id,
        omdd.field_name,
        CASE 
            WHEN omdd.field_type = 'String' THEN umd.field_value 
            ELSE udf.list_item_value 
        END
)
SELECT 
    mam.field_value AS field_value,
    mam.user_count AS total_users,
    laam.user_count AS total_users_attempted,
    lacm.user_count AS total_users_completed,
    atsm.average_time
FROM 
    moduleAudienceMapping mam
FULL OUTER JOIN 
    learnerActivityAnalyticsmapping laam ON mam.field_value = laam.field_value
FULL OUTER JOIN 
    learnerActivityCompletionMapping lacm ON mam.field_value = lacm.field_value
FULL OUTER JOIN 
    averageTimeSpentMapping atsm ON mam.field_value = atsm.field_value;