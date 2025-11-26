CREATE OR REPLACE FUNCTION public.evaluations_addevaluationresponsefromtypeformresponse(par_entityid integer, par_runentityid integer, par_userid integer, par_evaluationtype integer, par_answerjson text)
 RETURNS TABLE(var_evaluationid integer, var_evaluationrunid integer)
 LANGUAGE plpgsql
AS $function$

declare
    var_evaluationid integer default (select
        evaluation_id
        from public.evaluations
        where evaluation_entity_id = par_entityid and evaluation_type = par_evaluationtype);
    var_evaluationrunid integer default (select
        evaluation_run_id
        from public.evaluation_runs
        where evaluation_id = var_evaluationid and (evaluation_run_entity_id = par_runentityid or evaluation_run_entity_id is null));
begin
    if var_evaluationid is not null and var_evaluationrunid is not null then
        delete from public.evaluation_responses
            where evaluation_id = var_evaluationid and evaluation_run_id = var_evaluationrunid and evaluator_user_id = par_userid;

        if not exists (select
            evaluation_audience_id
            from public.evaluation_audiences
            where evaluation_id = var_evaluationid and evaluation_run_id = var_evaluationrunid and evaluator_user_id = par_userid) then
            insert into public.evaluation_audiences (evaluation_id, evaluation_run_id, evaluator_user_id, evaluatee_user_id, evaluation_category, evaluation_status, updated_on)
            values (var_evaluationid, var_evaluationrunid, par_userid, par_userid, 1, 0, timezone('utc', current_timestamp(6)));
        end if;
        
        
        insert into evaluation_responses
        	(
        		evaluation_id,
        		evaluation_run_id,
        		evaluator_user_id,
        		evaluatee_user_id,
        		evaluation_question_id,
        		external_question_id,
        		points,
        		yes_or_no,
        		choice,
        		response_text,
        		updated_on
        	)
        	select
        	var_evaluationid,
        	var_evaluationrunid,
        	par_userid,
        	par_userid,
        	null,
        	aj->'field'->>'id',
        	(aj->'number')::int as points,
        	(aj->'boolean')::int as yesno,
        	aj->>'choice',
        	aj->>'text',
        	getutcdate()
			from json_array_elements (par_answerjson) aj;
        
        update public.evaluation_responses
        set evaluation_question_id = (select
            evaluation_question_id
            from public.evaluation_questions
            where evaluation_id = var_evaluationid and lower(external_question_id) = lower(evaluation_responses.external_question_id))
            where evaluation_id = var_evaluationid and evaluation_run_id = var_evaluationrunid and evaluator_user_id = par_userid;
        update public.evaluation_audiences
        set evaluation_status = 1, updated_on = timezone('utc', current_timestamp(6))
            where evaluator_user_id = par_userid and evaluation_run_id = var_evaluationrunid and evaluation_status = 0;
        return query
        select
            var_evaluationid as evaluationid, var_evaluationrunid as evaluationrunid;
    end if;
end;
$function$
;