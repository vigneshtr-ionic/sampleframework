CREATE OR REPLACE FUNCTION public.evaluations_get_questions_for_evaluation_category(par_evaluationid integer, par_evaluationcategory integer, par_evaluationrunid integer)
 RETURNS TABLE(evaluationid integer, questionid integer, questiontype integer, questionsubtype integer, evaluationcategory integer, question text, ismandatory boolean, points numeric, choices text, skillid integer)
 LANGUAGE plpgsql
AS $function$

BEGIN
   return query 
    SELECT
        evaluation_questions.evaluation_id AS evaluationid, evaluation_questions.evaluation_question_id AS questionid, evaluation_question_type AS questiontype, COALESCE(evaluation_question_sub_type, 0) AS questionsubtype, evaluation_questions.evaluation_category AS evaluationcategory, evaluation_question AS question, evaluation_questions.is_mandatory AS ismandatory, points, evaluation_questions.choices, evaluation_skill_id AS skillid
        FROM public.evaluations
        INNER JOIN public.evaluation_questions
            ON evaluations.evaluation_id = evaluation_questions.evaluation_id
        INNER JOIN public.evaluation_aggregations
            ON evaluation_aggregations.evaluation_id = evaluation_aggregations.evaluation_id AND evaluation_questions.evaluation_question_id = evaluation_aggregations.evaluation_question_id
        WHERE evaluations.evaluation_id = par_evaluationId AND evaluation_type = 2 AND evaluation_questions.evaluation_category = par_evaluationCategory AND evaluation_run_id = par_evaluationRunId AND aggregation_type = 1;
END;
$function$
;