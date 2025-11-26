WITH moduleAudienceMapping AS (
    SELECT 
        User_Meta_Data.field_id,
        Organisation_Meta_Data_Definitions.field_name,
        COALESCE(CASE 
                   WHEN field_type = 'String' THEN User_Meta_Data.field_value 
                   ELSE List_Item_Value 
               END, '') AS field_value,
        COUNT(DISTINCT User_Meta_Data.user_id) AS user_count
    FROM 
        Organisation_Meta_Data_Definitions
    INNER JOIN 
        User_Meta_Data ON Organisation_Meta_Data_Definitions.field_id = User_Meta_Data.field_id
    LEFT JOIN 
        User_Defined_Fields_List_Master ON User_Meta_Data.field_id = User_Defined_Fields_List_Master.field_id 
                                         AND User_Meta_Data.field_value = User_Defined_Fields_List_Master.list_item_id::VARCHAR
    INNER JOIN 
        Module_Audiences ON User_Meta_Data.user_id = Module_Audiences.user_id
    WHERE 
        User_Meta_Data.field_id = @fieldId 
        AND Module_Audiences.module_id = (SELECT module_id FROM Module_Activities_Mapping WHERE activity_id = @activityId)
    GROUP BY 
        User_Meta_Data.field_id,
        Organisation_Meta_Data_Definitions.field_name,
        CASE 
            WHEN field_type = 'String' THEN User_Meta_Data.field_value 
            ELSE List_Item_Value 
        END
),
learnerActivityAnalyticsmapping AS (
    SELECT 
        User_Meta_Data.field_id,
        Organisation_Meta_Data_Definitions.field_name,
        COALESCE(CASE 
                   WHEN field_type = 'String' THEN User_Meta_Data.field_value 
                   ELSE List_Item_Value 
               END, '') AS field_value,
        COUNT(DISTINCT User_Meta_Data.user_id) AS user_count
    FROM 
        Organisation_Meta_Data_Definitions
    INNER JOIN 
        User_Meta_Data ON Organisation_Meta_Data_Definitions.field_id = User_Meta_Data.field_id
    LEFT JOIN 
        User_Defined_Fields_List_Master ON User_Meta_Data.field_id = User_Defined_Fields_List_Master.field_id 
                                         AND User_Meta_Data.field_value = User_Defined_Fields_List_Master.list_item_id::VARCHAR
    INNER JOIN 
        Learner_Activity_Analytics ON User_Meta_Data.user_id = Learner_Activity_Analytics.user_id
    WHERE 
        User_Meta_Data.field_id = @fieldId 
        AND Learner_Activity_Analytics.activity_id = @activityId
    GROUP BY 
        User_Meta_Data.field_id,
        Organisation_Meta_Data_Definitions.field_name,
        CASE 
            WHEN field_type = 'String' THEN User_Meta_Data.field_value 
            ELSE List_Item_Value 
        END
),
learnerActivityCompletionMapping AS (
    SELECT 
        User_Meta_Data.field_id,
        Organisation_Meta_Data_Definitions.field_name,
        COALESCE(CASE 
                   WHEN field_type = 'String' THEN User_Meta_Data.field_value 
                   ELSE List_Item_Value 
               END, '') AS field_value,
        COUNT(DISTINCT User_Meta_Data.user_id) AS user_count
    FROM 
        Organisation_Meta_Data_Definitions
    INNER JOIN 
        User_Meta_Data ON Organisation_Meta_Data_Definitions.field_id = User_Meta_Data.field_id
    LEFT JOIN 
        User_Defined_Fields_List_Master ON User_Meta_Data.field_id = User_Defined_Fields_List_Master.field_id 
                                         AND User_Meta_Data.field_value = User_Defined_Fields_List_Master.list_item_id::VARCHAR
    INNER JOIN 
        Learner_Activity_Completion ON User_Meta_Data.user_id = Learner_Activity_Completion.user_id
    WHERE 
        User_Meta_Data.field_id = @fieldId 
        AND Learner_Activity_Completion.activity_id = @activityId 
        AND Learner_Activity_Completion.completion_metadata IS NOT NULL 
        AND (CAST((Learner_Activity_Completion.completion_metadata->>'total_correct') AS DECIMAL) / @questionCount * 100) >= @percentageRequired
    GROUP BY 
        User_Meta_Data.field_id,
        Organisation_Meta_Data_Definitions.field_name,
        CASE 
            WHEN field_type = 'String' THEN User_Meta_Data.field_value 
            ELSE List_Item_Value 
        END
),
averageTimeSpentMapping AS (
    SELECT 
        User_Meta_Data.field_id,
        Organisation_Meta_Data_Definitions.field_name,
        COALESCE(CASE 
                   WHEN field_type = 'String' THEN User_Meta_Data.field_value 
                   ELSE List_Item_Value 
               END, '') AS field_value,
        AVG((Learner_Activity_Completion.completion_metadata->>'time')::INT) AS average_time
    FROM 
        Organisation_Meta_Data_Definitions
    INNER JOIN 
        User_Meta_Data ON Organisation_Meta_Data_Definitions.field_id = User_Meta_Data.field_id
    LEFT JOIN 
        User_Defined_Fields_List_Master ON User_Meta_Data.field_id = User_Defined_Fields_List_Master.field_id 
                                         AND User_Meta_Data.field_value = User_Defined_Fields_List_Master.list_item_id::VARCHAR
    INNER JOIN 
        Learner_Activity_Completion ON User_Meta_Data.user_id = Learner_Activity_Completion.user_id
    WHERE 
        User_Meta_Data.field_id = @fieldId 
        AND Learner_Activity_Completion.activity_id = @activityId 
        AND Learner_Activity_Completion.completion_metadata IS NOT NULL
    GROUP BY 
        User_Meta_Data.field_id,
        Organisation_Meta_Data_Definitions.field_name,
        CASE 
            WHEN field_type = 'String' THEN User_Meta_Data.field_value 
            ELSE List_Item_Value 
        END
)
SELECT 
    moduleAudienceMapping.field_value AS fieldValue,
    moduleAudienceMapping.user_count AS totalUsers,
    learnerActivityAnalyticsmapping.user_count AS totalUsersAttempted,
    learnerActivityCompletionMapping.user_count AS totalUsersCompleted,
    averageTimeSpentMapping.average_time AS averageTime
FROM 
    moduleAudienceMapping
FULL OUTER JOIN learnerActivityAnalyticsmapping 
    ON moduleAudienceMapping.field_value = learnerActivityAnalyticsmapping.field_value
FULL OUTER JOIN learnerActivityCompletionMapping 
    ON moduleAudienceMapping.field_value = learnerActivityCompletionMapping.field_value
FULL OUTER JOIN averageTimeSpentMapping 
    ON moduleAudienceMapping.field_value = averageTimeSpentMapping.field_value;