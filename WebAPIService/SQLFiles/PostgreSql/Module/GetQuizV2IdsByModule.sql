WITH vars AS (
    SELECT 13 as quizV2TypeId
)

SELECT
    Activity_meta_information->>'quizId' AS quizId
FROM
    module_activities_mapping mam
    JOIN activities a ON a.activity_id = mam.activity_id
WHERE
    a.activity_type_id = (SELECT quizV2TypeId FROM vars)
    AND module_id = @moduleId