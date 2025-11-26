CREATE OR REPLACE FUNCTION public.evaluations_getevaluteesforevaluationcategory(par_userid integer, par_evaluationid integer, par_evaluationrunid integer, par_evaluationcategory integer)
 RETURNS TABLE(evaluatee_user_id integer, user_name text, display_name text, profile_pic text, responses json)
 LANGUAGE plpgsql
AS $function$
/* -- end of script 26 */
declare
    var_columnencrytpionenabled varchar(50);
begin
    
    select (setting_value::json)->'piiDataEncyrpted' into var_columnencrytpionenabled from application_settings where setting_id = 41;
    
    return query
    select
        evaluatee_user_id as evaluteeuserid, user_name as evaluteeusername, display_name as evaluteename, profile_pic as evaluteeimage, (select
            json_agg(temp_1)
            from (select
                evaluation_response_id, evaluation_responses.evaluation_id, evaluation_run_id, evaluator_user_id, evaluatee_user_id, evaluation_responses.evaluation_question_id, evaluation_responses.points, evaluation_questions.points, yes_or_no, choice, response_text, evaluation_skill_id
                from public.evaluation_responses
                inner join public.evaluation_questions
                    on evaluation_responses.evaluation_id = evaluation_questions.evaluation_id and evaluation_responses.evaluation_question_id = evaluation_questions.evaluation_question_id
                where evaluation_responses.evaluation_id = par_evaluationid and evaluation_run_id = par_evaluationrunid and evaluator_user_id = par_userid and evaluatee_user_id = evaluation_audiences.evaluatee_user_id) as temp_1) as responses
        from public.evaluations
        inner join public.evaluation_runs
            on evaluations.evaluation_id = evaluation_runs.evaluation_id
        inner join public.evaluation_audiences
            on evaluations.evaluation_id = evaluation_audiences.evaluation_id and evaluation_runs.evaluation_run_id = evaluation_audiences.evaluation_run_id
        inner join public.users
            on evaluation_audiences.evaluatee_user_id = users.user_id
        where evaluations.evaluation_id = par_evaluationid and evaluation_audiences.evaluation_run_id = par_evaluationrunid and evaluator_user_id = par_userid and evaluation_type = 2 and evaluation_category = par_evaluationcategory and ((evaluation_runs.evaluation_end_date is null and (evaluation_audiences.evaluation_end_date is null or timezone('utc', current_timestamp(6)) <= evaluation_audiences.evaluation_end_date)) or timezone('utc', current_timestamp(6)) <= evaluation_runs.evaluation_end_date);
end;
$function$
;