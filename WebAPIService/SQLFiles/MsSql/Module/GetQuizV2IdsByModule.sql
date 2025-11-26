Declare @quizV2TypeId INT = 13;
select
    JSON_VALUE(Activity_meta_information, '$.quizId')
from
    module_activities_mapping mam
    join activities a on a.activity_id = mam.activity_id
where
    a.activity_type_id = @quizV2TypeId
    and module_id = @moduleId
    and isJSON(Activity_meta_information) = 1