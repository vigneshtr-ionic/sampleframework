SELECT 
-- Seems thease values not even using, just have updated
NULL as viewSource,
NULL as category,
Cumulative_Time_Spent as timespent
FROM Module_Audiences 
WHERE module_id = @moduleId and user_id = @userId