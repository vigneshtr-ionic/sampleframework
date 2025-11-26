CREATE OR REPLACE FUNCTION public.evaluations_insert_evaluation_run(par_evaluationid integer, par_evaluationruntype integer, par_evaluationrunentityid integer, par_evaluationrundescription character varying, par_evaluationrunlaunchdate timestamp with time zone, par_audiencecount integer, par_audiencecompleted integer, par_userattributes text, par_localetext text, par_evaluationenddate timestamp with time zone)
 RETURNS TABLE(evaluation_run_id integer)
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_evaluationRunId INTEGER;
    var_loopCounter INTEGER DEFAULT 1;
    var_entityId INTEGER;
    var_evaluationType INTEGER;
BEGIN
    -- Insert into evaluation_runs and get the inserted ID
    INSERT INTO public.evaluation_runs (
        evaluation_id, evaluation_run_type, evaluation_run_entity_id, 
        evaluation_run_description, evaluation_run_launch_date, 
        audience_count, audience_completed, user_attributes, 
        updated_on, locale_text, evaluation_end_date
    ) 
    VALUES (
        par_evaluationid, par_evaluationruntype, par_evaluationrunentityid, 
        par_evaluationrundescription, par_evaluationrunlaunchdate, 
        par_audiencecount, par_audiencecompleted, par_userattributes, 
        CURRENT_TIMESTAMP, par_localetext, par_evaluationenddate
    )
    RETURNING evaluation_run_id INTO var_evaluationRunId;

    -- Loop for aggregations
    WHILE var_loopCounter <= 3 LOOP
        -- Insert logic for Evaluation_Aggregations
        INSERT INTO public.evaluation_aggregations (
            evaluation_id,
            evaluation_run_id,
            evaluation_question_id,
            external_question_id,
            aggregation_type,
            aggregation_value,
            choices,
            updated_on
        )
        SELECT
            eq.evaluation_id,
            var_evaluationRunId,
            eq.evaluation_question_id,
            eq.external_question_id,
            var_loopCounter,
            0,
            CASE
                WHEN eq.evaluation_question_type = 1 AND var_loopCounter IN (1, 3) THEN
                    (
                        SELECT jsonb_agg(jsonb_build_object('label', n::text, 'aggregateValue', 0))
                        FROM generate_series(1, 10) n
                        WHERE n <= eq.points
                    )
                WHEN eq.evaluation_question_type = 2 AND var_loopCounter IN (1, 3) THEN
                    (
                        SELECT jsonb_agg(jsonb_build_object('label', label, 'aggregateValue', 0))
                        FROM (VALUES ('yes'), ('no')) AS labels(label)
                    )
                WHEN eq.evaluation_question_type = 3 AND var_loopCounter IN (1, 3) THEN
                    (
                        SELECT jsonb_agg(jsonb_build_object('label', value->>'label', 'aggregateValue', 0))
                        FROM jsonb_array_elements_text(eq.choices) AS value
                    )
                ELSE
                    '[]'::jsonb
            END,
            timezone('UTC', CURRENT_TIMESTAMP(6))
        FROM public.evaluation_questions eq
        WHERE eq.evaluation_id = par_evaluationid;
        
        var_loopCounter := var_loopCounter + 1;
    END LOOP;

    -- Get evaluation entity id and type
    SELECT
        e.evaluation_entity_id, e.evaluation_type
    INTO var_entityId, var_evaluationType
    FROM public.evaluations e
    WHERE e.evaluation_id = par_evaluationid;

    -- Condition based inserts for Evaluation_Audiences
    IF var_evaluationType = 1 THEN
        INSERT INTO public.evaluation_audiences (
            evaluation_id,
            evaluation_run_id,
            evaluator_user_id,
            evaluatee_user_id,
            evaluation_category,
            evaluation_status,
            updated_on
        )
        SELECT
            par_evaluationid,
            var_evaluationRunId,
            ma.user_id,
            ma.user_id,
            1,
            0,
            CURRENT_TIMESTAMP
        FROM public.module_audiences ma
        WHERE ma.module_id = var_entityId
          AND (
              par_evaluationrunentityid IS NULL
              OR (
                  ma.audience_metadata IS NOT NULL
                  AND ma.audience_metadata IS JSON
                  AND (ma.audience_metadata->>'batchId')::int = par_evaluationrunentityid
              )
          );
    END IF;

    -- Update user attributes if necessary
    IF NULLIF(par_userattributes, '') IS NULL THEN
        UPDATE public.evaluation_runs er
        SET user_attributes = (SELECT e.target_criteria FROM public.evaluations e WHERE e.evaluation_id = par_evaluationid)
        WHERE er.evaluation_id = par_evaluationid AND er.evaluation_run_id = var_evaluationRunId;
    END IF;

    -- Additional condition for evaluation type 4
    IF var_evaluationType = 4 THEN
        INSERT INTO public.evaluation_audiences (
            evaluation_id,
            evaluation_run_id,
            evaluator_user_id,
            evaluatee_user_id,
            evaluation_category,
            evaluation_status,
            updated_on
        )
        SELECT
            par_evaluationid, var_evaluationRunId, ju.user_id, ju.user_id, 1, 0, CURRENT_TIMESTAMP
        FROM public.journey_users ju
        WHERE ju.journey_id = var_entityId AND par_evaluationrunentityid IS NULL;
    END IF;

    RETURN QUERY SELECT var_evaluationRunId;
END;
$function$
;