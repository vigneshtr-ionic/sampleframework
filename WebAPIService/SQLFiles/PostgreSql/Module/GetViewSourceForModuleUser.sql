SELECT 
    Audience_Metadata ->> 'viewSource' AS viewSource,
    Audience_Metadata ->> 'category' AS category,
    Cumulative_Time_Spent AS timespent
FROM 
    Module_Audiences 
WHERE 
    module_id = @moduleId 
    AND user_id = @userId;