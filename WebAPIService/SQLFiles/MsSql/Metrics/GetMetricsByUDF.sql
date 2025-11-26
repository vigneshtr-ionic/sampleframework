SELECT 
    moduleAudienceMapping.Field_Value AS fieldValue,
    moduleAudienceMapping.userCount AS totalUsers,
    learnerActivityAnalyticsmapping.userCount AS totalUsersAttempted,
    learnerActivityCompletionMapping.userCount AS totalUsersCompleted,
    averageTime
FROM
(
    SELECT 
        User_Meta_Data.Field_Id,
        Organisation_Meta_Data_Definitions.Field_Name,
        ISNULL(CASE 
                   WHEN Field_Type = 'String' THEN User_Meta_Data.Field_Value 
                   ELSE List_Item_Value 
               END, '') AS Field_Value,
        COUNT(DISTINCT User_Meta_Data.User_Id) AS userCount
    FROM 
        Organisation_Meta_Data_Definitions
    INNER JOIN 
        User_Meta_Data ON Organisation_Meta_Data_Definitions.Field_Id = User_Meta_Data.Field_Id
    LEFT JOIN 
        User_Defined_Fields_List_Master ON User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id 
                                         AND User_Meta_Data.Field_Value = CAST(User_Defined_Fields_List_Master.List_Item_Id AS NVARCHAR(300))
    INNER JOIN 
        Module_Audiences ON User_Meta_Data.User_Id = Module_Audiences.User_Id
    WHERE 
        User_Meta_Data.Field_Id = @fieldId 
        AND Module_Id = (SELECT Module_Id FROM Module_Activities_Mapping WHERE Activity_Id = @activityId)
    GROUP BY 
        User_Meta_Data.Field_Id,
        Organisation_Meta_Data_Definitions.Field_Name,
        CASE 
            WHEN Field_Type = 'String' THEN User_Meta_Data.Field_Value 
            ELSE List_Item_Value 
        END
) moduleAudienceMapping
FULL OUTER JOIN 
(
    SELECT 
        User_Meta_Data.Field_Id,
        Organisation_Meta_Data_Definitions.Field_Name,
        ISNULL(CASE 
                   WHEN Field_Type = 'String' THEN User_Meta_Data.Field_Value 
                   ELSE List_Item_Value 
               END, '') AS Field_Value,
        COUNT(DISTINCT User_Meta_Data.User_Id) AS userCount
    FROM 
        Organisation_Meta_Data_Definitions
    INNER JOIN 
        User_Meta_Data ON Organisation_Meta_Data_Definitions.Field_Id = User_Meta_Data.Field_Id
    LEFT JOIN 
        User_Defined_Fields_List_Master ON User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id 
                                         AND User_Meta_Data.Field_Value = CAST(User_Defined_Fields_List_Master.List_Item_Id AS NVARCHAR(300))
    INNER JOIN 
        Learner_Activity_Analytics ON User_Meta_Data.User_Id = Learner_Activity_Analytics.User_Id
    WHERE 
        User_Meta_Data.Field_Id = @fieldId 
        AND Activity_Id = @activityId
    GROUP BY 
        User_Meta_Data.Field_Id,
        Organisation_Meta_Data_Definitions.Field_Name,
        CASE 
            WHEN Field_Type = 'String' THEN User_Meta_Data.Field_Value 
            ELSE List_Item_Value 
        END
) learnerActivityAnalyticsmapping ON moduleAudienceMapping.Field_Value = learnerActivityAnalyticsmapping.Field_Value
FULL OUTER JOIN
(
    SELECT 
        User_Meta_Data.Field_Id,
        Organisation_Meta_Data_Definitions.Field_Name,
        ISNULL(CASE 
                   WHEN Field_Type = 'String' THEN User_Meta_Data.Field_Value 
                   ELSE List_Item_Value 
               END, '') AS Field_Value,
        COUNT(DISTINCT User_Meta_Data.User_Id) AS userCount
    FROM 
        Organisation_Meta_Data_Definitions
    INNER JOIN 
        User_Meta_Data ON Organisation_Meta_Data_Definitions.Field_Id = User_Meta_Data.Field_Id
    LEFT JOIN 
        User_Defined_Fields_List_Master ON User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id 
                                         AND User_Meta_Data.Field_Value = CAST(User_Defined_Fields_List_Master.List_Item_Id AS NVARCHAR(300))
    INNER JOIN 
        Learner_Activity_Completion ON User_Meta_Data.User_Id = Learner_Activity_Completion.User_Id
    CROSS APPLY 
        OPENJSON(Completion_Metadata, '$') 
        WITH (
            totalAnswered INT '$.total_answered',
            totalCorrect INT '$.total_correct',
            totalIncorrect INT '$.total_incorrect'
        )
    WHERE 
        User_Meta_Data.Field_Id = @fieldId 
        AND Activity_Id = @activityId 
        AND Completion_Metadata != ''  
        AND (CAST(totalCorrect AS DECIMAL) / @questionCount * 100) >= @percentageRequired
    GROUP BY 
        User_Meta_Data.Field_Id,
        Organisation_Meta_Data_Definitions.Field_Name,
        CASE 
            WHEN Field_Type = 'String' THEN User_Meta_Data.Field_Value 
            ELSE List_Item_Value 
        END
) learnerActivityCompletionMapping ON moduleAudienceMapping.Field_Value = learnerActivityCompletionMapping.Field_Value
FULL OUTER JOIN
(
    SELECT 
        User_Meta_Data.Field_Id,
        Organisation_Meta_Data_Definitions.Field_Name,
        ISNULL(CASE 
                   WHEN Field_Type = 'String' THEN User_Meta_Data.Field_Value 
                   ELSE List_Item_Value 
               END, '') AS Field_Value,
        AVG(time) AS averageTime
    FROM 
        Organisation_Meta_Data_Definitions
    INNER JOIN 
        User_Meta_Data ON Organisation_Meta_Data_Definitions.Field_Id = User_Meta_Data.Field_Id
    LEFT JOIN 
        User_Defined_Fields_List_Master ON User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id 
                                         AND User_Meta_Data.Field_Value = CAST(User_Defined_Fields_List_Master.List_Item_Id AS NVARCHAR(300))
    INNER JOIN 
        Learner_Activity_Completion ON User_Meta_Data.User_Id = Learner_Activity_Completion.User_Id
    CROSS APPLY 
        OPENJSON(Completion_Metadata, '$') 
        WITH (time INT '$.time')
    WHERE 
        User_Meta_Data.Field_Id = @fieldId 
        AND Activity_Id = @activityId 
        AND Completion_Metadata != ''
    GROUP BY 
        User_Meta_Data.Field_Id,
        Organisation_Meta_Data_Definitions.Field_Name,
        CASE 
            WHEN Field_Type = 'String' THEN User_Meta_Data.Field_Value 
            ELSE List_Item_Value 
        END
) averageTimeSpentMapping ON moduleAudienceMapping.Field_Value = averageTimeSpentMapping.Field_Value;
