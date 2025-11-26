CREATE OR REPLACE FUNCTION public.evaluations_get_skills_for_evaluation_category(par_evaluationid integer, par_evaluationcategory integer, par_evaluationrunid integer)
 RETURNS TABLE(skillid integer, skillname character varying, skillimageurl character varying, questioncount bigint, categoryid integer, categoryname character varying)
 LANGUAGE plpgsql
AS $function$

DECLARE
    var_EVALUATION_TYPE__FEEDBACK INTEGER DEFAULT 2;
    var_IsLxpClient NUMERIC(1, 0) DEFAULT public.islxpclient();
BEGIN
   return query
    SELECT
        skills.skill_id AS skillid, skill_name AS skillname, skill_image_url AS skillimageurl, COUNT(DISTINCT evaluation_questions.evaluation_question_id) AS questioncount,
        CASE var_IsLxpClient = 1
            WHEN TRUE THEN pc.category_id
            ELSE 0
        END AS categoryid,
        CASE var_IsLxpClient = 1
            WHEN TRUE THEN pc.category_name
            ELSE ''
        END AS categoryname
        FROM public.evaluations
        INNER JOIN public.evaluation_questions
            ON evaluations.evaluation_id = evaluation_questions.evaluation_id
        INNER JOIN public.skills
            ON evaluation_questions.evaluation_skill_id = skills.skill_id
        INNER JOIN public.evaluation_aggregations
            ON evaluation_aggregations.evaluation_id = evaluation_aggregations.evaluation_id AND evaluation_questions.evaluation_question_id = evaluation_aggregations.evaluation_question_id
        INNER JOIN public.programs AS p
            ON p.program_id = skills.program_id
        LEFT OUTER JOIN public.program_categories AS pc
            ON pc.category_id = p.program_category_id
        WHERE evaluations.evaluation_id = par_evaluationId AND evaluation_type = var_EVALUATION_TYPE__FEEDBACK AND evaluation_questions.evaluation_category = par_evaluationCategory AND evaluation_run_id = par_evaluationRunId
        GROUP BY skills.skill_id, skill_name, skill_image_url, pc.category_id, pc.category_name;
END;
$function$
;