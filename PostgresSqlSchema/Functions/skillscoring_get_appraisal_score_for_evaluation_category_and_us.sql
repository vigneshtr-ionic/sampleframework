CREATE OR REPLACE FUNCTION public.skillscoring_get_appraisal_score_for_evaluation_category_and_us(par_userid integer, par_skillid integer, par_evaluationcategory integer, par_evaluationid integer DEFAULT 0, par_evaluationrunid integer DEFAULT 0)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
declare
    var_appraisalscore numeric(18, 2);
begin
    /* table for calculating guided scale score */
    create temporary table temp_tblevaluationquestionswithchoices
    (points numeric(18, 2),
        evaluation_questionid integer,
        evaluation_skill_id integer,
        evaluation_category integer,
        label varchar(300),
        targetchoice boolean);
    
insert into temp_tblevaluationquestionswithchoices
    	select
    	a->>'points' points,
    	evaluation_question_id,
    	evaluation_skill_id,
    	evaluation_category,		
    	a->>'label' label,		
    	case when a->>'isTarget'='true' then true else false end 
    	from evaluation_questions
		cross join lateral json_array_elements(choices::json) a
		where choices is json 
    	and evaluation_skill_id = @skillid
    	and   evaluation_category = @evaluationcategory
    	and   (evaluation_question_sub_type = 1 and evaluation_question_type = 3);
    
    var_appraisalscore := (select
        avg(score)
        from
        /* points for rating 10, yes/no and likert questions */
        (select
            (r.points / 8) as score
            from public.evaluation_responses as r
            inner join public.evaluation_questions as q
                on r.evaluation_id = q.evaluation_id and r.evaluation_question_id = q.evaluation_question_id
            inner join public.evaluations as e
                on e.evaluation_id = r.evaluation_id
            inner join public.evaluation_audiences as s
                on s.evaluation_run_id = r.evaluation_run_id and s.evaluatee_user_id = r.evaluatee_user_id and s.evaluation_category = par_evaluationcategory and s.evaluation_status = 1
            where evaluation_skill_id = par_skillid and r.evaluatee_user_id = par_userid and e.evaluation_type = 2 and q.evaluation_category = par_evaluationcategory and evaluation_question_type != 4 and
            /* ignore text */
            (evaluation_question_type = 2 or
            /* yes/no */
            (evaluation_question_type = 1 and q.points = 10) or
            /* rating 10 */
            (evaluation_question_type = 3 and evaluation_question_sub_type != 1)
            /* ignore guided scale */
            ) and (par_evaluationid = 0 or r.evaluation_id = par_evaluationid) and (par_evaluationrunid = 0 or r.evaluation_run_id = par_evaluationrunid)
        union all
        /* points for rating 5 */
        select
            (r.points / 4) as score
            from public.evaluation_responses as r
            inner join public.evaluation_questions as q
                on r.evaluation_id = q.evaluation_id and r.evaluation_question_id = q.evaluation_question_id
            inner join public.evaluations as e
                on e.evaluation_id = r.evaluation_id
            inner join public.evaluation_audiences as s
                on s.evaluation_run_id = r.evaluation_run_id and s.evaluatee_user_id = r.evaluatee_user_id and s.evaluation_category = par_evaluationcategory and s.evaluation_status = 1
            where evaluation_skill_id = par_skillid and r.evaluatee_user_id = par_userid and e.evaluation_type = 2 and q.evaluation_category = par_evaluationcategory and (evaluation_question_type = 1 and q.points = 5) and (par_evaluationid = 0 or r.evaluation_id = par_evaluationid) and (par_evaluationrunid = 0 or r.evaluation_run_id = par_evaluationrunid)
        union all
        /* points for guided scale */
        select
            (case
                when points / target <= 1.25 then points / target
                else 1.25
            end) as score
            from (select
                c.points, (select
                    points
                    from temp_tblevaluationquestionswithchoices
                    where targetchoice = 1 and evaluation_questionid = evaluation_question_id) as target
                from public.evaluation_responses as r
                inner join temp_tblevaluationquestionswithchoices as c
                    on r.evaluation_question_id = evaluation_questionid and lower(r.choice) = lower(label)
                inner join public.evaluation_audiences as s
                    on s.evaluation_run_id = r.evaluation_run_id and s.evaluatee_user_id = r.evaluatee_user_id and s.evaluation_category = par_evaluationcategory and s.evaluation_status = 1
                where evaluation_skill_id = par_skillid and r.evaluatee_user_id = par_userid and c.evaluation_category = par_evaluationcategory and (par_evaluationid = 0 or r.evaluation_id = par_evaluationid) and (par_evaluationrunid = 0 or r.evaluation_run_id = par_evaluationrunid)) as t) as t1);
    drop table if exists temp_tblevaluationquestionswithchoices;
    return var_appraisalscore * 100;
end;
$function$
;